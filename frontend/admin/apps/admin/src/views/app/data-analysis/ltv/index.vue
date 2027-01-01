<script lang="ts" setup>
import type { ubaservicev1_LTVResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchLTV, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(30));
const loading = ref(false);
const dimension = ref<'channel' | 'none'>('none');

const data = ref<ubaservicev1_LTVResponse>();
const dayAxis = [0, 1, 3, 7, 14, 30, 60, 90];

const PALETTE = [
  '#3b82f6',
  '#06b6d4',
  '#8b5cf6',
  '#10b981',
  '#f59e0b',
  '#ec4899',
];

const seriesRows = computed(() => {
  const points = data.value?.points ?? [];
  const overallLabel = $t('page.analytics.overall');
  const labels = [...new Set(points.map((p) => p.label || overallLabel))];
  return labels.map((label, idx) => {
    const dayValues: Record<number, null | number> = {};
    for (const dn of dayAxis) {
      const pt = points.find(
        (p) => (p.label || overallLabel) === label && Number(p.dayN) === dn,
      );
      dayValues[dn] = pt ? Number(pt.ltv ?? 0) : null;
    }
    return {
      color: PALETTE[idx % PALETTE.length],
      dayValues,
      label,
      values: dayAxis.map((dn) => dayValues[dn] ?? null),
    };
  });
});

const hasData = computed(() => seriesRows.value.length > 0);
function milestoneValue(day: number): number {
  const first = seriesRows.value[0];
  if (!first) return 0;
  return Number(first.dayValues[day] ?? 0);
}

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const chartOption = computed(() => {
  const dark = isDark.value;
  const axisColor = dark ? '#94a3b8' : '#64748b';
  const splitColor = dark
    ? 'rgba(148, 163, 184, 0.10)'
    : 'rgba(15, 23, 42, 0.06)';
  const axisLineColor = dark ? '#263349' : '#e2e8f0';
  const cardBg = dark ? '#111827' : '#ffffff';

  return {
    animationDuration: 450,
    animationEasing: 'cubicOut',
    color: PALETTE,
    grid: { bottom: 44, containLabel: true, left: 16, right: 32, top: 28 },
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
    series: seriesRows.value.map((s) => ({
      areaStyle: {
        color: {
          colorStops: [
            { color: `${s.color}42`, offset: 0 },
            { color: `${s.color}12`, offset: 0.6 },
            { color: `${s.color}00`, offset: 1 },
          ],
          type: 'linear',
          x: 0,
          x2: 0,
          y: 0,
          y2: 1,
        },
      },
      connectNulls: true,
      data: s.values,
      emphasis: { scale: 1.35 },
      itemStyle: { borderColor: s.color, borderWidth: 2, color: cardBg },
      lineStyle: {
        color: s.color,
        shadowBlur: 10,
        shadowColor: `${s.color}44`,
        shadowOffsetY: 3,
        width: 2.5,
      },
      name: s.label,
      showSymbol: true,
      smooth: 0.35,
      symbol: 'circle',
      symbolSize: 7,
      type: 'line',
    })),
    tooltip: {
      axisPointer: {
        lineStyle: { color: 'rgba(59,130,246,0.45)', type: 'dashed' },
        type: 'line',
      },
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      extraCssText: dark
        ? 'box-shadow: 0 12px 28px rgba(0,0,0,0.45); border-radius: 8px; padding: 10px 12px;'
        : 'box-shadow: 0 12px 28px rgba(15,23,42,0.10); border-radius: 8px; padding: 10px 12px;',
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: { color: axisColor, fontSize: 11, margin: 12 },
      axisLine: { lineStyle: { color: axisLineColor } },
      axisTick: { show: false },
      boundaryGap: false,
      data: dayAxis.map((d) => `D${d}`),
      type: 'category',
    },
    yAxis: {
      axisLabel: { color: axisColor, fontSize: 11 },
      splitLine: { lineStyle: { color: splitColor, type: 'dashed' } },
      type: 'value',
    },
  } as any;
});

async function syncChart() {
  if (!hasData.value) return;
  await nextTick();
  renderEcharts(chartOption.value as any, true);
}

async function load() {
  loading.value = true;
  try {
    data.value = await fetchLTV({
      dimension: dimension.value === 'channel' ? 'channel' : undefined,
      timeRange: range.value,
    });
  } catch {
    data.value = undefined;
  } finally {
    loading.value = false;
    void syncChart();
  }
}

function handleExport() {
  if (!hasData.value) return;
  exportCsv(
    'ltv-analysis',
    ['group', ...dayAxis.map((d) => `D${d}`)],
    seriesRows.value.map((r) => [
      r.label,
      ...dayAxis.map((d) =>
        r.dayValues[d] !== null ? Number(r.dayValues[d]).toFixed(2) : '',
      ),
    ]),
  );
}

function onToolbarChange(payload: { endMs: number; startMs: number }) {
  range.value = { endMs: payload.endMs, startMs: payload.startMs };
  void load();
}

watch(dimension, () => void load());
watch([chartOption, isDark], () => void syncChart());
void load();
</script>

<template>
  <Page auto-content-height>
    <!-- 顶部标题栏 -->
    <div class="mb-4 flex flex-wrap items-center justify-between gap-3">
      <div class="flex items-center gap-3">
        <div
          class="bg-primary/10 text-primary flex size-9 items-center justify-center rounded-lg"
        >
          <IconifyIcon class="size-5" icon="lucide:wallet" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.ltv') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{
              dimension === 'channel'
                ? $t('page.analytics.channel')
                : $t('page.analytics.overall')
            }}
          </p>
        </div>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <AnalyticsToolbar
          :end-ms="range.endMs"
          :show-granularity="false"
          :start-ms="range.startMs"
          @change="onToolbarChange"
        />
        <a-button :loading="loading" @click="load">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:refresh-cw" />
          </template>
        </a-button>
        <a-button :disabled="!hasData" @click="handleExport">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:download" />
          </template>
          {{ $t('page.analytics.exportCsv') }}
        </a-button>
      </div>
    </div>

    <!-- 分组切换栏 -->
    <div
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center gap-3 rounded-xl border px-4 py-3 shadow-sm"
    >
      <span class="text-muted-foreground text-xs font-medium">
        {{ $t('page.analytics.groupBy') }}
      </span>
      <div
        class="border-border/70 bg-muted/40 inline-flex items-center rounded-lg border p-0.5"
      >
        <button
          :class="
            dimension === 'none'
              ? 'bg-primary text-primary-foreground shadow-sm'
              : 'text-muted-foreground hover:text-foreground'
          "
          class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium transition-all"
          type="button"
          @click="dimension = 'none'"
        >
          {{ $t('page.analytics.overall') }}
        </button>
        <button
          :class="
            dimension === 'channel'
              ? 'bg-primary text-primary-foreground shadow-sm'
              : 'text-muted-foreground hover:text-foreground'
          "
          class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium transition-all"
          type="button"
          @click="dimension = 'channel'"
        >
          {{ $t('page.analytics.channel') }}
        </button>
      </div>
    </div>

    <!-- 4 张里程碑 KPI 卡片 -->
    <div class="mb-4 grid grid-cols-2 gap-3.5 md:grid-cols-4">
      <div
        v-for="(item, idx) in [
          { day: 1, icon: 'lucide:calendar', bg: 'bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400' },
          { day: 7, icon: 'lucide:trending-up', bg: 'bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400' },
          { day: 30, icon: 'lucide:wallet', bg: 'bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400' },
          { day: 90, icon: 'lucide:crown', bg: 'bg-violet-500/10 text-violet-500 dark:bg-violet-500/15 dark:text-violet-400' },
        ]"
        :key="idx"
        class="border-border/70 bg-card rounded-xl border p-4 shadow-sm"
      >
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            D{{ item.day }} LTV
          </span>
          <span :class="item.bg" class="flex size-8 items-center justify-center rounded-lg">
            <IconifyIcon :icon="item.icon" class="size-4" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ milestoneValue(item.day).toFixed(2) }}
        </div>
      </div>
    </div>

    <!-- LTV 曲线图 -->
    <div
      class="border-border/70 bg-card relative mb-4 overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.ltv') }}
        </span>
      </div>
      <div class="p-4">
        <div
          v-show="!loading && !hasData"
          class="flex h-[320px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <div v-show="loading || hasData" class="h-[360px] w-full">
          <EchartsUI ref="chartRef" height="100%" width="100%" />
        </div>
      </div>
    </div>

    <!-- 里程碑明细表 -->
    <div
      v-if="hasData"
      class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm"
    >
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.funnelDetailTitle') }}
        </span>
      </div>
      <div class="p-3">
        <vxe-table
          :column-config="{ resizable: true }"
          :data="seriesRows"
          :row-config="{ keyField: 'label' }"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column :min-width="120" :title="$t('page.analytics.groupBy')" field="label">
            <template #default="{ row }">
              <div class="flex items-center gap-2">
                <span :style="{ backgroundColor: row.color }" class="size-2 rounded-full" />
                <span class="font-medium">{{ row.label }}</span>
              </div>
            </template>
          </vxe-column>
          <vxe-column
            v-for="d in dayAxis"
            :key="d"
            :title="`D${d}`"
            :width="86"
            align="right"
          >
            <template #default="{ row }">
              <span class="tabular-nums">
                {{
                  row.dayValues[d] !== null
                    ? Number(row.dayValues[d]).toFixed(2)
                    : '—'
                }}
              </span>
            </template>
          </vxe-column>
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
