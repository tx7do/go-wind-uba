<script lang="ts" setup>
import type {
  AnalyticsDimension,
  AnalyticsGranularity,
  AnalyticsMetric,
} from '#/api';
import type {
  ubaservicev1_EventSeries,
  ubaservicev1_EventTrendRequest,
  ubaservicev1_EventTrendResponse,
  ubaservicev1_PropertyFilter,
  ubaservicev1_PropertyFilter_FieldScope,
  ubaservicev1_PropertyFilter_Operator,
} from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import dayjs from 'dayjs';

import { fetchEventTrend, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';
import { useEventOptions } from '../components/use-event-options';

const { isDark } = usePreferences();

// ==============================
// 查询条件状态
// ==============================
const range = ref(lastDaysRange(7));
const granularity = ref<AnalyticsGranularity>(
  'ANALYTICS_GRANULARITY_UNSPECIFIED',
);
const selectedEvents = ref<string[]>([]);
const metric = ref<AnalyticsMetric>('COUNT');
const dimension = ref<string>(''); // 空=不拆分
const chartType = ref<'bar' | 'line' | 'pie' | 'table'>('line');

interface FilterRow {
  field: string;
  op: ubaservicev1_PropertyFilter_Operator;
  scope: ubaservicev1_PropertyFilter_FieldScope;
  values: string;
}
const filterRows = ref<FilterRow[]>([]);

const loading = ref(false);
const data = ref<ubaservicev1_EventTrendResponse>();

// ==============================
// 事件下拉数据源（Schema + 实际已上报事件，兼容 Doris / ClickHouse）
// ==============================
const { eventOptions } = useEventOptions();

// ==============================
// 下拉选项
// ==============================
const metricOptions: { label: string; value: AnalyticsMetric }[] = [
  { label: $t('page.analytics.count'), value: 'COUNT' },
  { label: $t('page.analytics.activeUsers'), value: 'UNIQUE_USER' },
  { label: $t('page.analytics.metricSumAmount'), value: 'SUM_AMOUNT' },
  { label: $t('page.analytics.metricAvgAmount'), value: 'AVG_AMOUNT' },
  { label: $t('page.analytics.metricPerUser'), value: 'PER_USER' },
];

const dimensionOptions: { label: string; value: AnalyticsDimension }[] = [
  { label: $t('page.analytics.dimPlatform'), value: 'platform' },
  { label: $t('page.analytics.accessSource'), value: 'channel' },
  { label: $t('page.analytics.dimCountry'), value: 'country' },
  { label: $t('page.analytics.dimAppVersion'), value: 'app_version' },
  { label: $t('page.analytics.eventName'), value: 'event_name' },
  { label: $t('page.analytics.dimOs'), value: 'os' },
];

const scopeOptions: {
  label: string;
  value: ubaservicev1_PropertyFilter_FieldScope;
}[] = [
  { label: $t('page.analytics.scopeDimension'), value: 'DIMENSION' },
  { label: $t('page.analytics.scopeContext'), value: 'EVENT_CONTEXT' },
  { label: $t('page.analytics.scopeProperty'), value: 'EVENT_PROPERTY' },
  { label: $t('page.analytics.scopeMetric'), value: 'EVENT_METRIC' },
];

const opOptions: {
  label: string;
  value: ubaservicev1_PropertyFilter_Operator;
}[] = [
  { label: $t('page.analytics.opEq'), value: 'EQ' },
  { label: $t('page.analytics.opNeq'), value: 'NEQ' },
  { label: $t('page.analytics.opContains'), value: 'CONTAINS' },
  { label: $t('page.analytics.opIn'), value: 'IN' },
  { label: $t('page.analytics.opGt'), value: 'GT' },
  { label: $t('page.analytics.opGte'), value: 'GTE' },
  { label: $t('page.analytics.opLt'), value: 'LT' },
  { label: $t('page.analytics.opLte'), value: 'LTE' },
];

const chartTypeOptions = computed<
  { icon: string; label: string; value: 'bar' | 'line' | 'pie' | 'table' }[]
>(() => [
  {
    icon: 'lucide:trending-up',
    label: $t('page.analytics.lineChart'),
    value: 'line',
  },
  {
    icon: 'lucide:bar-chart-3',
    label: $t('page.analytics.barChart'),
    value: 'bar',
  },
  {
    icon: 'lucide:pie-chart',
    label: $t('page.analytics.pieChart'),
    value: 'pie',
  },
  {
    icon: 'lucide:table-2',
    label: $t('page.analytics.tableView'),
    value: 'table',
  },
]);

const activeMetricLabel = computed(
  () => metricOptions.find((m) => m.value === metric.value)?.label ?? '',
);
const activeDimensionLabel = computed(
  () =>
    dimensionOptions.find((d) => d.value === dimension.value)?.label ??
    $t('page.analytics.noSplit'),
);

function addFilterRow() {
  filterRows.value.push({
    field: '',
    op: 'EQ',
    scope: 'DIMENSION',
    values: '',
  });
}
function removeFilterRow(idx: number) {
  filterRows.value.splice(idx, 1);
}
function clearFilterRows() {
  filterRows.value = [];
}

// ==============================
// 构造请求并加载
// ==============================
function buildRequest(): ubaservicev1_EventTrendRequest {
  const queries =
    selectedEvents.value.length > 0
      ? selectedEvents.value.map((e) => ({
          eventName: e,
          metric: metric.value,
        }))
      : [{ metric: metric.value }];

  const filters: ubaservicev1_PropertyFilter[] = filterRows.value
    .filter((r) => r.field.trim() !== '')
    .map((r) => ({
      field: r.field.trim(),
      op: r.op,
      scope: r.scope,
      values:
        r.op === 'IN'
          ? r.values
              .split(',')
              .map((v) => v.trim())
              .filter(Boolean)
          : [r.values],
    }));

  return {
    dimension: dimension.value || undefined,
    globalFilter: filters.length > 0 ? { filters } : undefined,
    granularity: granularity.value,
    queries,
    timeRange: range.value,
  };
}

async function load() {
  loading.value = true;
  try {
    data.value = await fetchEventTrend(buildRequest());
  } catch {
    data.value = undefined;
  } finally {
    loading.value = false;
  }
}

function handleExport() {
  const resp = data.value;
  if (!resp) return;
  const series =
    resp.series && resp.series.length > 0
      ? resp.series
      : [{ name: 'value', points: resp.points }];
  const rows: (null | number | string | undefined)[][] = [];
  for (const s of series) {
    for (const p of s.points || []) {
      rows.push([
        p.timestamp ? new Date(Number(p.timestamp)).toISOString() : '',
        s.name,
        p.value,
      ]);
    }
  }
  exportCsv('event-trend', ['timestamp', 'series', 'value'], rows);
}

function onToolbarChange(payload: {
  endMs: number;
  granularity: AnalyticsGranularity;
  startMs: number;
}) {
  range.value = { endMs: payload.endMs, startMs: payload.startMs };
  granularity.value = payload.granularity;
  load();
}

watch([selectedEvents, metric, dimension, filterRows], load, { deep: true });
void load();

// ==============================
// 图表与统计数据
// ==============================
const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const allTimestamps = computed(() => {
  const set = new Set<number>();
  for (const s of data.value?.series ?? []) {
    for (const p of s.points ?? []) {
      if (p.timestamp) set.add(Number(p.timestamp));
    }
  }
  return [...set].sort((a, b) => a - b);
});

const seriesData = computed(() => {
  const series = data.value?.series ?? [];
  return series.map((s: ubaservicev1_EventSeries) => {
    const m = new Map<number, number>();
    for (const p of s.points ?? []) {
      if (p.timestamp) m.set(Number(p.timestamp), Number(p.value ?? 0));
    }
    return {
      data: allTimestamps.value.map((ts) => m.get(ts) ?? 0),
      name: s.name || '',
      total: Number(s.total ?? 0),
      type: chartType.value === 'bar' ? 'bar' : 'line',
    };
  });
});

const hasData = computed(() => (data.value?.series?.length ?? 0) > 0);

// KPI 汇总
const totalSum = computed(() =>
  (data.value?.series ?? []).reduce((acc, s) => acc + Number(s.total ?? 0), 0),
);
const bucketTotals = computed(() =>
  allTimestamps.value.map((ts, idx) => ({
    ts,
    value: seriesData.value.reduce((acc, s) => acc + (s.data[idx] ?? 0), 0),
  })),
);
const peakBucket = computed(() => {
  if (bucketTotals.value.length === 0) return null;
  return bucketTotals.value.reduce((max, cur) =>
    cur.value >= max.value ? cur : max,
  );
});
const avgPerBucket = computed(() => {
  const n = allTimestamps.value.length;
  if (n === 0) return 0;
  return totalSum.value / n;
});
const peakLabel = computed(() => {
  if (!peakBucket.value) return '—';
  const fmt = granularity.value === 'HOUR' ? 'MM-DD HH:mm' : 'MM-DD';
  return dayjs(peakBucket.value.ts).format(fmt);
});

const PALETTE = [
  '#3b82f6',
  '#06b6d4',
  '#8b5cf6',
  '#10b981',
  '#f59e0b',
  '#ec4899',
];

function tooltipStyle() {
  const dark = isDark.value;
  return {
    backgroundColor: dark ? '#161f30' : '#ffffff',
    borderColor: dark ? '#263349' : '#e5eaf2',
    borderWidth: 1,
    extraCssText: dark
      ? 'box-shadow: 0 12px 28px rgba(0,0,0,0.45); border-radius: 8px; padding: 10px 12px;'
      : 'box-shadow: 0 12px 28px rgba(15,23,42,0.10); border-radius: 8px; padding: 10px 12px;',
    textStyle: {
      color: dark ? '#f8fafc' : '#0f172a',
      fontSize: 12,
    },
  };
}

function formatCompactNumber(val: number): string {
  if (Math.abs(val) >= 1_000_000) return `${(val / 1_000_000).toFixed(1)}M`;
  if (Math.abs(val) >= 1_000) return `${(val / 1_000).toFixed(1)}k`;
  return String(val);
}

const lineBarOption = computed(() => {
  const dark = isDark.value;
  const fmt = granularity.value === 'HOUR' ? 'MM-DD HH:mm' : 'MM-DD';
  const axisColor = dark ? '#94a3b8' : '#64748b';
  const labelColor = dark ? '#cbd5e1' : '#334155';
  const splitLineColor = dark
    ? 'rgba(148, 163, 184, 0.10)'
    : 'rgba(15, 23, 42, 0.06)';
  const axisLineColor = dark ? '#263349' : '#e2e8f0';
  const cardBg = dark ? '#111827' : '#ffffff';
  const showBarLabel =
    seriesData.value.length <= 2 && allTimestamps.value.length <= 16;

  return {
    animationDuration: 450,
    animationEasing: 'cubicOut',
    color: PALETTE,
    grid: {
      bottom: 46,
      containLabel: true,
      left: 16,
      right: 24,
      top: 30,
    },
    legend: {
      bottom: 0,
      icon: 'circle',
      itemGap: 20,
      itemHeight: 8,
      itemWidth: 8,
      left: 'center',
      textStyle: { color: axisColor, fontSize: 12 },
      type: 'scroll',
    },
    series: seriesData.value.map((s, idx) => {
      const color = PALETTE[idx % PALETTE.length];
      if (chartType.value === 'bar') {
        return {
          backgroundStyle: {
            borderRadius: [6, 6, 0, 0],
            color: dark
              ? 'rgba(148, 163, 184, 0.05)'
              : 'rgba(15, 23, 42, 0.03)',
          },
          barGap: '18%',
          barMaxWidth: 36,
          data: s.data,
          emphasis: {
            itemStyle: {
              shadowBlur: 14,
              shadowColor: `${color}55`,
            },
          },
          itemStyle: {
            borderRadius: [6, 6, 0, 0],
            color: {
              colorStops: [
                { color, offset: 0 },
                { color: `${color}88`, offset: 1 },
              ],
              type: 'linear',
              x: 0,
              x2: 0,
              y: 0,
              y2: 1,
            },
          },
          label: {
            color: labelColor,
            fontSize: 11,
            fontWeight: 500,
            formatter: (params: any) =>
              Number(params.value) > 0
                ? formatCompactNumber(Number(params.value))
                : '',
            position: 'top',
            show: showBarLabel,
          },
          name: s.name,
          showBackground: true,
          type: 'bar',
        };
      }
      return {
        areaStyle: {
          color: {
            colorStops: [
              { color: `${color}4d`, offset: 0 },
              { color: `${color}18`, offset: 0.55 },
              { color: `${color}00`, offset: 1 },
            ],
            type: 'linear',
            x: 0,
            x2: 0,
            y: 0,
            y2: 1,
          },
        },
        data: s.data,
        emphasis: {
          scale: 1.35,
        },
        itemStyle: {
          borderColor: color,
          borderWidth: 2,
          color: cardBg,
        },
        lineStyle: {
          color,
          shadowBlur: 10,
          shadowColor: `${color}4d`,
          shadowOffsetY: 3,
          width: 2.5,
        },
        name: s.name,
        showSymbol: allTimestamps.value.length <= 16,
        smooth: 0.35,
        symbol: 'circle',
        symbolSize: 7,
        type: 'line',
      };
    }),
    tooltip: {
      ...tooltipStyle(),
      axisPointer: {
        lineStyle: {
          color: dark ? 'rgba(59,130,246,0.45)' : 'rgba(59,130,246,0.35)',
          type: 'dashed',
          width: 1,
        },
        shadowStyle: {
          color: dark ? 'rgba(59,130,246,0.06)' : 'rgba(59,130,246,0.05)',
        },
        type: chartType.value === 'bar' ? 'shadow' : 'line',
      },
      formatter: (params: any) => {
        const list = Array.isArray(params) ? params : [params];
        if (list.length === 0) return '';
        const titleColor = dark ? '#94a3b8' : '#64748b';
        const valColor = dark ? '#f8fafc' : '#0f172a';
        const header = `<div style="font-size:11px;color:${titleColor};margin-bottom:6px;font-weight:500;">${list[0].axisValue}</div>`;
        const rows = list
          .map(
            (p: any) =>
              `<div style="display:flex;align-items:center;justify-content:space-between;gap:16px;font-size:12px;line-height:1.6;">
                <span style="display:inline-flex;align-items:center;gap:6px;">
                  <span style="width:8px;height:8px;border-radius:999px;background:${p.color};display:inline-block;"></span>
                  <span>${p.seriesName}</span>
                </span>
                <span style="font-weight:600;color:${valColor};font-variant-numeric:tabular-nums;">${Number(p.value ?? 0).toLocaleString()}</span>
              </div>`,
          )
          .join('');
        return header + rows;
      },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: { color: axisColor, fontSize: 11, margin: 12 },
      axisLine: { lineStyle: { color: axisLineColor } },
      axisTick: { show: false },
      boundaryGap: chartType.value === 'bar',
      data: allTimestamps.value.map((ts) => dayjs(ts).format(fmt)),
      type: 'category',
    },
    yAxis: {
      axisLabel: {
        color: axisColor,
        fontSize: 11,
        formatter: (val: number) => formatCompactNumber(val),
      },
      splitLine: { lineStyle: { color: splitLineColor, type: 'dashed' } },
      splitNumber: 5,
      type: 'value',
    },
  } as any;
});

const pieOption = computed(() => {
  const dark = isDark.value;
  const series = data.value?.series ?? [];
  const axisColor = dark ? '#94a3b8' : '#64748b';
  const nameColor = dark ? '#e2e8f0' : '#1e293b';
  const valColor = dark ? '#94a3b8' : '#64748b';
  const cardBg = dark ? '#111827' : '#ffffff';

  return {
    animationDuration: 500,
    animationEasing: 'cubicOut',
    color: PALETTE,
    legend: {
      bottom: 0,
      icon: 'circle',
      itemGap: 18,
      itemHeight: 8,
      itemWidth: 8,
      left: 'center',
      textStyle: { color: axisColor, fontSize: 12 },
      type: 'scroll',
    },
    series: [
      {
        avoidLabelOverlap: true,
        center: ['50%', '46%'],
        data: series
          .map((s) => ({
            name: s.name || '',
            value: Number(s.total ?? 0),
          }))
          .sort((a, b) => b.value - a.value),
        emphasis: {
          itemStyle: {
            shadowBlur: 18,
            shadowColor: dark ? 'rgba(0,0,0,0.45)' : 'rgba(15,23,42,0.18)',
          },
          scale: true,
          scaleSize: 6,
        },
        itemStyle: {
          borderColor: cardBg,
          borderRadius: 6,
          borderWidth: 3,
        },
        label: {
          formatter: '{name|{b}}\n{val|{c} ({d}%)}',
          rich: {
            name: {
              color: nameColor,
              fontSize: 12,
              fontWeight: 500,
              lineHeight: 18,
            },
            val: {
              color: valColor,
              fontSize: 11,
              lineHeight: 16,
            },
          },
          show: true,
        },
        labelLine: {
          length: 14,
          length2: 18,
          lineStyle: {
            color: dark ? '#334155' : '#cbd5e1',
          },
          smooth: 0.25,
        },
        radius: ['52%', '76%'],
        type: 'pie',
      },
    ],
    tooltip: {
      ...tooltipStyle(),
      formatter: (p: any) =>
        `<div style="font-size:12px;line-height:1.6;">
          <div style="display:flex;align-items:center;gap:6px;margin-bottom:2px;">
            <span style="width:8px;height:8px;border-radius:999px;background:${p.color};display:inline-block;"></span>
            <span style="font-weight:500;">${p.name}</span>
          </div>
          <div style="font-weight:600;font-variant-numeric:tabular-nums;">${Number(p.value ?? 0).toLocaleString()} <span style="font-weight:400;opacity:0.75;">(${p.percent}%)</span></div>
        </div>`,
      trigger: 'item',
    },
  } as any;
});

const chartOption = computed(() =>
  chartType.value === 'pie' ? pieOption.value : lineBarOption.value,
);

const chartCardTitle = computed(() => {
  const map: Record<typeof chartType.value, string> = {
    bar: $t('page.analytics.chartTitleBar'),
    line: $t('page.analytics.chartTitleLine'),
    pie: $t('page.analytics.chartTitlePie'),
    table: $t('page.analytics.chartTitleTable'),
  };
  return map[chartType.value];
});

// 表格视图数据：修复 protojson int64 字符串与 number 严格相等导致全 0 的问题
const tableColumns = computed(() => {
  const cols: any[] = [
    {
      field: 'time',
      fixed: 'left',
      minWidth: 150,
      title: $t('page.analytics.granularity'),
    },
  ];
  for (const s of data.value?.series ?? []) {
    cols.push({
      align: 'right',
      field: s.name,
      minWidth: 120,
      title: s.name,
    });
  }
  return cols;
});
const tableDataSource = computed(() => {
  const series = data.value?.series ?? [];
  const fmt = granularity.value === 'HOUR' ? 'YYYY-MM-DD HH:mm' : 'YYYY-MM-DD';
  return allTimestamps.value.map((ts) => {
    const row: Record<string, any> = { key: ts, time: dayjs(ts).format(fmt) };
    series.forEach((s) => {
      const p = (s.points ?? []).find((pt) => Number(pt.timestamp) === ts);
      row[s.name || ''] = p ? Number(p.value ?? 0) : 0;
    });
    return row;
  });
});

async function syncChart() {
  if (chartType.value === 'table' || !hasData.value) return;
  await nextTick();
  renderEcharts(chartOption.value as any, true);
}

watch([chartOption, isDark], () => {
  void syncChart();
});
watch(chartType, () => {
  void syncChart();
});
</script>

<template>
  <Page auto-content-height>
    <!-- 顶部标题栏 -->
    <div class="mb-4 flex flex-wrap items-center justify-between gap-3">
      <div class="flex items-center gap-3">
        <div
          class="bg-primary/10 text-primary flex size-9 items-center justify-center rounded-lg"
        >
          <IconifyIcon class="size-5" icon="lucide:trending-up" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.eventAnalysis') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ $t('page.analytics.eventTrendSubtitle') }}
          </p>
        </div>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <AnalyticsToolbar
          :end-ms="range.endMs"
          :granularity="granularity"
          :start-ms="range.startMs"
          @change="onToolbarChange"
        />
        <a-button :loading="loading" @click="load">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:refresh-cw" />
          </template>
        </a-button>
        <a-button :disabled="!data" @click="handleExport">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:download" />
          </template>
          {{ $t('page.analytics.exportCsv') }}
        </a-button>
      </div>
    </div>

    <!-- 查询条件构建器 -->
    <div
      class="border-border/70 bg-card mb-4 rounded-xl border p-4 shadow-sm transition-colors"
    >
      <div class="flex flex-wrap items-center justify-between gap-x-4 gap-y-3">
        <div class="flex flex-1 flex-wrap items-center gap-x-4 gap-y-3">
          <div class="flex min-w-[260px] flex-1 items-center gap-2 sm:max-w-sm">
            <span class="text-muted-foreground shrink-0 text-xs font-medium">
              {{ $t('page.analytics.selectEvent') }}
            </span>
            <a-select
              v-model:value="selectedEvents"
              :max-tag-count="2"
              :options="eventOptions"
              :placeholder="$t('page.analytics.allEvents')"
              allow-clear
              class="min-w-0 flex-1"
              mode="multiple"
              show-search
            />
          </div>

          <div class="flex items-center gap-2">
            <span class="text-muted-foreground shrink-0 text-xs font-medium">
              {{ $t('page.analytics.metric') }}
            </span>
            <a-select v-model:value="metric" class="w-32">
              <a-select-option
                v-for="opt in metricOptions"
                :key="opt.value"
                :value="opt.value"
              >
                {{ opt.label }}
              </a-select-option>
            </a-select>
          </div>

          <div class="flex items-center gap-2">
            <span class="text-muted-foreground shrink-0 text-xs font-medium">
              {{ $t('page.analytics.splitDimension') }}
            </span>
            <a-select
              v-model:value="dimension"
              :placeholder="$t('page.analytics.noSplit')"
              allow-clear
              class="w-36"
            >
              <a-select-option value="">
                {{ $t('page.analytics.noSplit') }}
              </a-select-option>
              <a-select-option
                v-for="opt in dimensionOptions"
                :key="opt.value"
                :value="opt.value"
              >
                {{ opt.label }}
              </a-select-option>
            </a-select>
          </div>
        </div>

        <!-- 分段式图表类型切换 -->
        <div
          class="border-border/70 bg-muted/40 inline-flex shrink-0 items-center rounded-lg border p-0.5"
        >
          <button
            v-for="opt in chartTypeOptions"
            :key="opt.value"
            :class="
              chartType === opt.value
                ? 'bg-primary text-primary-foreground shadow-sm'
                : 'text-muted-foreground hover:text-foreground'
            "
            class="inline-flex cursor-pointer items-center gap-1.5 rounded-md px-2.5 py-1 text-xs font-medium transition-all"
            type="button"
            @click="chartType = opt.value"
          >
            <IconifyIcon :icon="opt.icon" class="size-3.5" />
            <span>{{ opt.label }}</span>
          </button>
        </div>
      </div>

      <!-- 过滤条件（紧凑单行 / 展开多行） -->
      <div
        class="border-border/60 mt-3 flex flex-wrap items-start gap-2 border-t pt-3"
      >
        <div class="flex h-7 shrink-0 items-center gap-1.5">
          <IconifyIcon
            class="text-muted-foreground size-3.5"
            icon="lucide:list-filter"
          />
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.filterCondition') }}
          </span>
          <span
            v-if="filterRows.length > 0"
            class="bg-primary/15 text-primary rounded px-1.5 py-0.5 text-[11px] font-medium tabular-nums"
          >
            {{ filterRows.length }}
          </span>
        </div>

        <div class="flex min-w-0 flex-1 flex-col gap-2">
          <div
            v-for="(row, idx) in filterRows"
            :key="idx"
            class="bg-muted/30 border-border/50 flex flex-wrap items-center gap-2 rounded-lg border px-2 py-1.5"
          >
            <a-select v-model:value="row.scope" class="w-28" size="small">
              <a-select-option
                v-for="opt in scopeOptions"
                :key="opt.value"
                :value="opt.value"
              >
                {{ opt.label }}
              </a-select-option>
            </a-select>
            <a-input
              v-model:value="row.field"
              :placeholder="$t('page.analytics.filterField')"
              class="w-36"
              size="small"
            />
            <a-select v-model:value="row.op" class="w-24" size="small">
              <a-select-option
                v-for="opt in opOptions"
                :key="opt.value"
                :value="opt.value"
              >
                {{ opt.label }}
              </a-select-option>
            </a-select>
            <a-input
              v-model:value="row.values"
              :placeholder="
                row.op === 'IN'
                  ? `${$t('page.analytics.filterValue')} (v1,v2)`
                  : $t('page.analytics.filterValue')
              "
              class="w-44"
              size="small"
            />
            <a-button
              class="ml-auto"
              danger
              size="small"
              type="text"
              @click="removeFilterRow(idx)"
            >
              <template #icon>
                <IconifyIcon class="size-3.5" icon="lucide:x" />
              </template>
            </a-button>
          </div>

          <div class="flex items-center gap-2">
            <a-button size="small" type="dashed" @click="addFilterRow">
              <template #icon>
                <IconifyIcon class="size-3.5" icon="lucide:plus" />
              </template>
              {{ $t('page.analytics.addCondition') }}
            </a-button>
            <a-button
              v-if="filterRows.length > 0"
              size="small"
              type="text"
              @click="clearFilterRows"
            >
              {{ $t('page.analytics.clearConditions') }}
            </a-button>
          </div>
        </div>
      </div>
    </div>

    <!-- KPI 摘要卡片 -->
    <div class="mb-4 grid grid-cols-2 gap-3.5 lg:grid-cols-4">
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.totalEvents') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-blue-500/12 text-blue-500"
          >
            <IconifyIcon class="size-4" icon="lucide:activity" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ totalSum.toLocaleString() }}
        </div>
        <div class="text-muted-foreground mt-1 text-[11px]">
          {{ $t('page.analytics.metricLabel', { label: activeMetricLabel }) }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.bucketPeak') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-cyan-500/12 text-cyan-500"
          >
            <IconifyIcon class="size-4" icon="lucide:flame" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ (peakBucket?.value ?? 0).toLocaleString() }}
        </div>
        <div class="text-muted-foreground mt-1 text-[11px]">
          {{ $t('page.analytics.peakTime', { time: peakLabel }) }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.bucketAvg') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-violet-500/12 text-violet-500"
          >
            <IconifyIcon class="size-4" icon="lucide:gauge" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{
            avgPerBucket.toLocaleString(undefined, {
              maximumFractionDigits: 1,
            })
          }}
        </div>
        <div class="text-muted-foreground mt-1 text-[11px]">
          {{ $t('page.analytics.bucketCountSummary', { count: allTimestamps.length }) }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.seriesCount') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-emerald-500/12 text-emerald-500"
          >
            <IconifyIcon class="size-4" icon="lucide:layers" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ data?.series?.length ?? 0 }}
        </div>
        <div class="text-muted-foreground mt-1 text-[11px]">
          {{ $t('page.analytics.splitLabel', { label: activeDimensionLabel }) }}
        </div>
      </div>
    </div>

    <!-- 图表 / 表格卡片 -->
    <div
      class="border-border/70 bg-card relative overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div
        class="border-border/60 flex flex-wrap items-center justify-between gap-2 border-b px-4 py-3"
      >
        <div class="flex items-center gap-2">
          <span class="text-foreground text-sm font-semibold">
            {{ chartCardTitle }}
          </span>
          <span
            class="bg-muted/60 text-muted-foreground rounded-md px-2 py-0.5 text-[11px]"
          >
            {{ activeMetricLabel }}
          </span>
          <span
            v-if="dimension"
            class="bg-primary/10 text-primary rounded-md px-2 py-0.5 text-[11px]"
          >
            {{ $t('page.analytics.splitByTag', { label: activeDimensionLabel }) }}
          </span>
        </div>
        <span class="text-muted-foreground text-xs tabular-nums">
          {{
            selectedEvents.length > 0
              ? $t('page.analytics.selectedEventsCount', { count: selectedEvents.length })
              : $t('page.analytics.allEvents')
          }}
        </span>
      </div>

      <div class="p-4">
        <vxe-grid
          v-show="chartType === 'table'"
          :column-config="{ resizable: true }"
          :columns="tableColumns"
          :data="tableDataSource"
          :max-height="420"
          border="inner"
          round
          show-overflow
          size="small"
        />
        <div
          v-show="chartType !== 'table' && !loading && !hasData"
          class="flex h-[380px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noFilteredEvents')" />
        </div>
        <div
          v-show="chartType !== 'table' && (loading || hasData)"
          class="relative h-[400px] w-full"
        >
          <EchartsUI ref="chartRef" height="100%" width="100%" />
          <div
            v-show="chartType === 'pie' && hasData && !loading"
            class="pointer-events-none absolute inset-x-0 top-0 bottom-[10%] flex flex-col items-center justify-center"
          >
            <span class="text-muted-foreground text-xs font-medium">
              {{ $t('page.analytics.metricTotal', { label: activeMetricLabel }) }}
            </span>
            <span
              class="text-foreground mt-1 text-3xl font-semibold tracking-tight tabular-nums"
            >
              {{ totalSum.toLocaleString() }}
            </span>
          </div>
        </div>
      </div>
    </div>
  </Page>
</template>
