<script lang="ts" setup>
import type { ubaservicev1_AttributionResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchAttribution, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';
import { useEventOptions } from '../components/use-event-options';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const viewMode = ref<'bar' | 'pie'>('bar');

const conversionEvent = ref('pay_success');
const dimension = ref<'channel' | 'referer'>('channel');
const model = ref<'first_touch' | 'last_touch'>('last_touch');

const data = ref<ubaservicev1_AttributionResponse>();

// 事件下拉数据源（Schema + 实际已上报事件，兼容 Doris / ClickHouse）
const { eventOptions } = useEventOptions();

const PALETTE = [
  '#3b82f6',
  '#06b6d4',
  '#8b5cf6',
  '#10b981',
  '#f59e0b',
  '#ec4899',
  '#6366f1',
  '#14b8a6',
];

const rows = computed(() => {
  const list = [...(data.value?.buckets ?? [])]
    .map((b) => ({
      label: b.label || 'unknown',
      pct: Number(b.percentage ?? 0) * 100,
      uv: Number(b.converterUv ?? 0),
    }))
    .sort((a, b) => b.uv - a.uv);
  return list.map((item, idx) => ({
    ...item,
    color: PALETTE[idx % PALETTE.length],
    rank: idx + 1,
  }));
});

const hasData = computed(() => rows.value.length > 0);
const topTouchpoint = computed(() => rows.value[0] ?? null);
const activeDimLabel = computed(() =>
  dimension.value === 'channel'
    ? $t('page.analytics.channel')
    : $t('page.analytics.referer'),
);
const activeModelLabel = computed(() =>
  model.value === 'last_touch'
    ? $t('page.analytics.lastTouch')
    : $t('page.analytics.firstTouch'),
);

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

function tooltipBase() {
  const dark = isDark.value;
  return {
    backgroundColor: dark ? '#161f30' : '#ffffff',
    borderColor: dark ? '#263349' : '#e5eaf2',
    borderWidth: 1,
    extraCssText: dark
      ? 'box-shadow: 0 12px 28px rgba(0,0,0,0.45); border-radius: 8px; padding: 10px 12px;'
      : 'box-shadow: 0 12px 28px rgba(15,23,42,0.10); border-radius: 8px; padding: 10px 12px;',
    textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
  };
}

const barOption = computed(() => {
  const dark = isDark.value;
  const axisColor = dark ? '#94a3b8' : '#64748b';
  const labelColor = dark ? '#cbd5e1' : '#334155';
  const splitColor = dark
    ? 'rgba(148, 163, 184, 0.10)'
    : 'rgba(15, 23, 42, 0.06)';
  const axisLineColor = dark ? '#263349' : '#e2e8f0';

  return {
    animationDuration: 450,
    animationEasing: 'cubicOut',
    grid: {
      bottom: 30,
      containLabel: true,
      left: 16,
      right: 20,
      top: 28,
    },
    series: [
      {
        backgroundStyle: {
          borderRadius: [6, 6, 0, 0],
          color: dark
            ? 'rgba(148, 163, 184, 0.05)'
            : 'rgba(15, 23, 42, 0.03)',
        },
        barMaxWidth: 44,
        data: rows.value.map((r) => ({
          itemStyle: {
            borderRadius: [6, 6, 0, 0],
            color: {
              colorStops: [
                { color: r.color, offset: 0 },
                { color: `${r.color}88`, offset: 1 },
              ],
              type: 'linear',
              x: 0,
              x2: 0,
              y: 0,
              y2: 1,
            },
          },
          name: r.label,
          value: r.uv,
        })),
        label: {
          color: labelColor,
          fontSize: 12,
          fontWeight: 600,
          position: 'top',
          show: true,
        },
        name: $t('page.analytics.converterUv'),
        showBackground: true,
        type: 'bar',
      },
    ],
    tooltip: {
      ...tooltipBase(),
      axisPointer: {
        shadowStyle: {
          color: dark ? 'rgba(59,130,246,0.06)' : 'rgba(59,130,246,0.05)',
        },
        type: 'shadow',
      },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: {
        color: axisColor,
        fontSize: 12,
        interval: 0,
        margin: 12,
        rotate: rows.value.length > 6 ? 24 : 0,
      },
      axisLine: { lineStyle: { color: axisLineColor } },
      axisTick: { show: false },
      data: rows.value.map((r) => r.label),
      type: 'category',
    },
    yAxis: {
      axisLabel: { color: axisColor, fontSize: 11 },
      minInterval: 1,
      splitLine: { lineStyle: { color: splitColor, type: 'dashed' } },
      type: 'value',
    },
  } as any;
});

const pieOption = computed(() => {
  const dark = isDark.value;
  const cardBg = dark ? '#111827' : '#ffffff';
  const axisColor = dark ? '#94a3b8' : '#64748b';
  return {
    animationDuration: 450,
    animationEasing: 'cubicOut',
    color: PALETTE,
    legend: {
      bottom: 0,
      icon: 'circle',
      itemGap: 16,
      itemHeight: 8,
      itemWidth: 8,
      left: 'center',
      textStyle: { color: axisColor, fontSize: 12 },
      type: 'scroll',
    },
    series: [
      {
        center: ['50%', '45%'],
        data: rows.value.map((r) => ({ name: r.label, value: r.uv })),
        emphasis: { scale: true, scaleSize: 5 },
        itemStyle: {
          borderColor: cardBg,
          borderRadius: 6,
          borderWidth: 3,
        },
        label: { show: false },
        labelLine: { show: false },
        radius: ['52%', '76%'],
        type: 'pie',
      },
    ],
    tooltip: {
      ...tooltipBase(),
      formatter: '{b}: <b>{c}</b> ({d}%)',
      trigger: 'item',
    },
  } as any;
});

const activeOption = computed(() =>
  viewMode.value === 'pie' ? pieOption.value : barOption.value,
);

async function syncChart() {
  if (!hasData.value) return;
  await nextTick();
  renderEcharts(activeOption.value as any, true);
}

async function load() {
  const ev = conversionEvent.value.trim();
  if (!ev) return;
  loading.value = true;
  try {
    data.value = await fetchAttribution({
      conversionEvent: ev,
      dimension: dimension.value,
      model: model.value,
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
    `attribution-${conversionEvent.value}`,
    ['rank', dimension.value, 'converterUv', 'percentage'],
    rows.value.map((r) => [r.rank, r.label, r.uv, r.pct.toFixed(2)]),
  );
}

function onToolbarChange(payload: { endMs: number; startMs: number }) {
  range.value = { endMs: payload.endMs, startMs: payload.startMs };
  void load();
}

watch([dimension, model], () => void load());
watch([activeOption, isDark, viewMode], () => void syncChart());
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
          <IconifyIcon class="size-5" icon="lucide:target" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.attribution') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ conversionEvent }} · {{ activeDimLabel }} · {{ activeModelLabel }}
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

    <!-- 参数配置栏 -->
    <div
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center justify-between gap-3 rounded-xl border px-4 py-3 shadow-sm"
    >
      <div class="flex flex-wrap items-center gap-4">
        <div class="flex items-center gap-2">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.conversionEvent') }}
          </span>
          <a-select
            v-model:value="conversionEvent"
            :options="eventOptions"
            :placeholder="$t('page.analytics.stepInputPlaceholder')"
            allow-clear
            class="w-56"
            option-filter-prop="label"
            show-search
            size="small"
            @change="load"
          />
        </div>

        <div class="flex items-center gap-2">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.dimension') }}
          </span>
          <div
            class="border-border/70 bg-muted/40 inline-flex items-center rounded-lg border p-0.5"
          >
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
            <button
              :class="
                dimension === 'referer'
                  ? 'bg-primary text-primary-foreground shadow-sm'
                  : 'text-muted-foreground hover:text-foreground'
              "
              class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium transition-all"
              type="button"
              @click="dimension = 'referer'"
            >
              {{ $t('page.analytics.referer') }}
            </button>
          </div>
        </div>

        <div class="flex items-center gap-2">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.attributionModel') }}
          </span>
          <div
            class="border-border/70 bg-muted/40 inline-flex items-center rounded-lg border p-0.5"
          >
            <button
              :class="
                model === 'last_touch'
                  ? 'bg-primary text-primary-foreground shadow-sm'
                  : 'text-muted-foreground hover:text-foreground'
              "
              class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium transition-all"
              type="button"
              @click="model = 'last_touch'"
            >
              {{ $t('page.analytics.lastTouch') }}
            </button>
            <button
              :class="
                model === 'first_touch'
                  ? 'bg-primary text-primary-foreground shadow-sm'
                  : 'text-muted-foreground hover:text-foreground'
              "
              class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium transition-all"
              type="button"
              @click="model = 'first_touch'"
            >
              {{ $t('page.analytics.firstTouch') }}
            </button>
          </div>
        </div>

        <a-button :loading="loading" size="small" type="primary" @click="load">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:play" />
          </template>
          {{ $t('page.analytics.runAnalysis') }}
        </a-button>
      </div>

      <div
        class="border-border/70 bg-muted/40 inline-flex shrink-0 items-center rounded-lg border p-0.5"
      >
        <button
          :class="
            viewMode === 'bar'
              ? 'bg-primary text-primary-foreground shadow-sm'
              : 'text-muted-foreground hover:text-foreground'
          "
          class="inline-flex cursor-pointer items-center gap-1.5 rounded-md px-2.5 py-1 text-xs font-medium transition-all"
          type="button"
          @click="viewMode = 'bar'"
        >
          <IconifyIcon class="size-3.5" icon="lucide:bar-chart-3" />
          <span>{{ $t('page.analytics.barChart') }}</span>
        </button>
        <button
          :class="
            viewMode === 'pie'
              ? 'bg-primary text-primary-foreground shadow-sm'
              : 'text-muted-foreground hover:text-foreground'
          "
          class="inline-flex cursor-pointer items-center gap-1.5 rounded-md px-2.5 py-1 text-xs font-medium transition-all"
          type="button"
          @click="viewMode = 'pie'"
        >
          <IconifyIcon class="size-3.5" icon="lucide:pie-chart" />
          <span>{{ $t('page.analytics.pieChart') }}</span>
        </button>
      </div>
    </div>

    <!-- 3 KPI 摘要卡片 -->
    <div class="mb-4 grid grid-cols-1 gap-3.5 sm:grid-cols-3">
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.totalConverters') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:users" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(data?.totalConverters ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.touchpointCount') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:layers" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ rows.length }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            TOP 1 ({{ activeDimLabel }})
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:crown" />
          </span>
        </div>
        <div class="mt-2 flex items-baseline justify-between gap-2">
          <span
            class="text-foreground truncate text-2xl font-semibold tracking-tight"
          >
            {{ topTouchpoint?.label ?? '—' }}
          </span>
          <span
            v-if="topTouchpoint"
            class="text-primary shrink-0 text-xs font-semibold tabular-nums"
          >
            {{ topTouchpoint.pct.toFixed(1) }}%
          </span>
        </div>
      </div>
    </div>

    <!-- 主内容区：左图表 / 右明细表 -->
    <div class="grid grid-cols-1 gap-4 lg:grid-cols-12">
      <div
        class="border-border/70 bg-card relative overflow-hidden rounded-xl border shadow-sm lg:col-span-7"
      >
        <a-spin
          v-if="loading"
          class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
        />
        <div class="border-border/60 border-b px-4 py-3">
          <span class="text-foreground text-sm font-semibold">
            {{ activeDimLabel }} · {{ activeModelLabel }}
          </span>
        </div>
        <div class="p-4">
          <div
            v-show="!loading && !hasData"
            class="flex h-[340px] items-center justify-center"
          >
            <a-empty :description="$t('page.analytics.noData')" />
          </div>
          <div
            v-show="loading || hasData"
            class="relative h-[360px] w-full"
          >
            <EchartsUI ref="chartRef" height="100%" width="100%" />
            <div
              v-show="viewMode === 'pie' && hasData && !loading"
              class="pointer-events-none absolute inset-x-0 top-[45%] flex -translate-y-1/2 flex-col items-center justify-center"
            >
              <span class="text-muted-foreground text-xs font-medium">
                {{ $t('page.analytics.totalConverters') }}
              </span>
              <span
                class="text-foreground mt-1 text-2xl font-semibold tracking-tight tabular-nums"
              >
                {{ Number(data?.totalConverters ?? 0).toLocaleString() }}
              </span>
            </div>
          </div>
        </div>
      </div>

      <div
        class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm lg:col-span-5"
      >
        <div class="border-border/60 border-b px-4 py-3">
          <span class="text-foreground text-sm font-semibold">
            {{ $t('page.analytics.funnelDetailTitle') }}
          </span>
        </div>
        <div class="p-3">
          <vxe-table
            :column-config="{ resizable: true }"
            :data="rows"
            :max-height="360"
            :row-config="{ keyField: 'label' }"
            border="inner"
            round
            show-overflow
            size="small"
          >
            <vxe-column
              :title="$t('page.analytics.index')"
              :width="56"
              align="center"
              field="rank"
            />
            <vxe-column
              :min-width="110"
              :title="activeDimLabel"
              field="label"
            >
              <template #default="{ row }">
                <div class="flex items-center gap-2">
                  <span
                    :style="{ backgroundColor: row.color }"
                    class="inline-block size-2 shrink-0 rounded-full"
                  />
                  <span class="truncate font-medium">{{ row.label }}</span>
                </div>
              </template>
            </vxe-column>
            <vxe-column
              :title="$t('page.analytics.converterUv')"
              :width="92"
              align="right"
              field="uv"
            >
              <template #default="{ row }">
                <span class="font-semibold tabular-nums">
                  {{ row.uv.toLocaleString() }}
                </span>
              </template>
            </vxe-column>
            <vxe-column
              :title="$t('page.analytics.percentage')"
              :width="112"
              align="right"
            >
              <template #default="{ row }">
                <div class="flex items-center justify-end gap-1.5">
                  <div class="bg-muted/40 h-1.5 w-10 overflow-hidden rounded-full">
                    <div
                      :style="{
                        width: `${Math.min(row.pct, 100)}%`,
                        backgroundColor: row.color,
                      }"
                      class="h-full rounded-full"
                    />
                  </div>
                  <span class="text-muted-foreground w-11 text-right text-[11px] tabular-nums">
                    {{ row.pct.toFixed(1) }}%
                  </span>
                </div>
              </template>
            </vxe-column>
          </vxe-table>
        </div>
      </div>
    </div>
  </Page>
</template>
