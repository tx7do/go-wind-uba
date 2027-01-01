<script lang="ts" setup>
import type { ubaservicev1_MatrixResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchMatrix, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

type MatrixDim = 'event_category' | 'event_name' | 'object_type' | 'platform';

const range = ref(lastDaysRange(7));
const loading = ref(false);
const dimension = ref<MatrixDim>('event_name');

const data = ref<ubaservicev1_MatrixResponse>();

const dimensionOptions = computed<{ label: string; value: MatrixDim }[]>(() => [
  { label: $t('page.analytics.eventName'), value: 'event_name' },
  { label: $t('page.analytics.eventCategory'), value: 'event_category' },
  { label: $t('page.analytics.objectType'), value: 'object_type' },
  { label: $t('page.analytics.platform'), value: 'platform' },
]);

const QUADRANT_META: Record<
  string,
  { color: string; key: string; labelFn: () => string }
> = {
  core: {
    color: '#f43f5e',
    key: 'core',
    labelFn: () => $t('page.analytics.quadrantCore'),
  },
  edge: {
    color: '#64748b',
    key: 'edge',
    labelFn: () => $t('page.analytics.quadrantEdge'),
  },
  niche: {
    color: '#8b5cf6',
    key: 'niche',
    labelFn: () => $t('page.analytics.quadrantNiche'),
  },
  star: {
    color: '#f59e0b',
    key: 'star',
    labelFn: () => $t('page.analytics.quadrantStar'),
  },
};

const rows = computed(() => {
  return (data.value?.points ?? [])
    .map((p) => {
      const q = p.quadrant ?? 'edge';
      const meta = QUADRANT_META[q] ?? QUADRANT_META.edge!;
      return {
        color: meta.color,
        label: p.label ?? '-',
        quadrant: q,
        quadrantLabel: meta.labelFn(),
        x: Number(p.x ?? 0),
        y: Number(p.y ?? 0),
      };
    })
    .sort((a, b) => b.y - a.y);
});

const hasData = computed(() => rows.value.length > 0);
const quadrantCounts = computed(() => {
  const counts: Record<string, number> = {
    core: 0,
    edge: 0,
    niche: 0,
    star: 0,
  };
  for (const r of rows.value) {
    counts[r.quadrant] = (counts[r.quadrant] ?? 0) + 1;
  }
  return counts;
});

const activeDimLabel = computed(
  () =>
    dimensionOptions.value.find((d) => d.value === dimension.value)?.label ??
    '',
);

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const chartOption = computed(() => {
  const dark = isDark.value;
  const axisColor = dark ? '#94a3b8' : '#64748b';
  const labelColor = dark ? '#cbd5e1' : '#334155';
  const splitColor = dark
    ? 'rgba(148, 163, 184, 0.10)'
    : 'rgba(15, 23, 42, 0.06)';
  const axisLineColor = dark ? '#263349' : '#e2e8f0';
  const xT = Number(data.value?.xThreshold ?? 0);
  const yT = Number(data.value?.yThreshold ?? 0);

  const groups: Record<string, { label: string; value: [number, number, string] }[]> = {};
  for (const r of rows.value) {
    if (!groups[r.quadrant]) groups[r.quadrant] = [];
    groups[r.quadrant]!.push({
      label: r.label,
      value: [r.x, r.y, r.label],
    });
  }

  const series = Object.keys(groups).map((q, idx) => {
    const meta = QUADRANT_META[q] ?? QUADRANT_META.edge!;
    return {
      data: groups[q],
      emphasis: {
        itemStyle: {
          shadowBlur: 16,
          shadowColor: `${meta.color}88`,
        },
        scale: 1.35,
      },
      itemStyle: {
        color: meta.color,
        opacity: 0.9,
      },
      label: {
        color: labelColor,
        fontSize: 11,
        formatter: (p: any) => p.value[2],
        position: 'right',
        show: rows.value.length <= 20,
      },
      markLine:
        idx === 0
          ? {
              data: [
                {
                  label: {
                    color: axisColor,
                    fontSize: 11,
                    formatter: `${$t('page.analytics.median')}: ${xT}`,
                  },
                  xAxis: xT,
                },
                {
                  label: {
                    color: axisColor,
                    fontSize: 11,
                    formatter: `${$t('page.analytics.median')}: ${yT}`,
                  },
                  yAxis: yT,
                },
              ],
              lineStyle: {
                color: dark ? '#475569' : '#94a3b8',
                type: 'dashed',
                width: 1,
              },
              silent: true,
              symbol: 'none',
            }
          : undefined,
      name: meta.labelFn(),
      symbolSize: (val: number[]) =>
        Math.max(12, Math.min(28, 10 + Math.sqrt(val[1] ?? 0) * 2.5)),
      type: 'scatter',
    };
  });

  return {
    animationDuration: 450,
    grid: {
      bottom: 48,
      containLabel: true,
      left: 24,
      right: 64,
      top: 36,
    },
    legend: {
      icon: 'circle',
      itemGap: 18,
      itemHeight: 8,
      itemWidth: 8,
      textStyle: { color: axisColor, fontSize: 12 },
      top: 0,
    },
    series,
    tooltip: {
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      extraCssText: dark
        ? 'box-shadow: 0 12px 28px rgba(0,0,0,0.45); border-radius: 8px; padding: 10px 12px;'
        : 'box-shadow: 0 12px 28px rgba(15,23,42,0.10); border-radius: 8px; padding: 10px 12px;',
      formatter: (params: any) =>
        `<div style="font-size:12px;line-height:1.6;">
          <div style="font-weight:600;margin-bottom:4px;">${params.value[2]}</div>
          <div>${$t('page.analytics.users')}: <b style="font-variant-numeric:tabular-nums;">${params.value[0]}</b></div>
          <div>${$t('page.analytics.frequency')}: <b style="font-variant-numeric:tabular-nums;">${params.value[1]}</b></div>
          <div>${params.seriesName}</div>
        </div>`,
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
    },
    xAxis: {
      axisLabel: { color: axisColor, fontSize: 11 },
      axisLine: { lineStyle: { color: axisLineColor } },
      minInterval: 1,
      name: $t('page.analytics.xAxisUsers'),
      nameGap: 28,
      nameLocation: 'middle',
      nameTextStyle: { color: axisColor, fontSize: 12 },
      splitLine: { lineStyle: { color: splitColor, type: 'dashed' } },
      type: 'value',
    },
    yAxis: {
      axisLabel: { color: axisColor, fontSize: 11 },
      axisLine: { lineStyle: { color: axisLineColor } },
      minInterval: 1,
      name: $t('page.analytics.yAxisFrequency'),
      nameGap: 40,
      nameLocation: 'middle',
      nameTextStyle: { color: axisColor, fontSize: 12 },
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
    data.value = await fetchMatrix({
      dimension: dimension.value,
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
    `matrix-${dimension.value}`,
    ['label', 'quadrant', 'users', 'frequency'],
    rows.value.map((r) => [r.label, r.quadrantLabel, r.x, r.y]),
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
          <IconifyIcon class="size-5" icon="lucide:layout-grid" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.matrix') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ activeDimLabel }}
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

    <!-- 维度切换栏 -->
    <div
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center gap-3 rounded-xl border px-4 py-3 shadow-sm"
    >
      <span class="text-muted-foreground text-xs font-medium">
        {{ $t('page.analytics.dimension') }}
      </span>
      <div
        class="border-border/70 bg-muted/40 inline-flex flex-wrap items-center rounded-lg border p-0.5"
      >
        <button
          v-for="opt in dimensionOptions"
          :key="opt.value"
          :class="
            dimension === opt.value
              ? 'bg-primary text-primary-foreground shadow-sm'
              : 'text-muted-foreground hover:text-foreground'
          "
          class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium transition-all"
          type="button"
          @click="dimension = opt.value"
        >
          {{ opt.label }}
        </button>
      </div>
    </div>

    <!-- 4 象限 KPI 卡片 -->
    <div class="mb-4 grid grid-cols-2 gap-3.5 md:grid-cols-4">
      <div
        v-for="q in ['core', 'star', 'niche', 'edge']"
        :key="q"
        class="border-border/70 bg-card rounded-xl border p-4 shadow-sm"
      >
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ QUADRANT_META[q]?.labelFn() }}
          </span>
          <span
            :style="{
              backgroundColor: `${QUADRANT_META[q]?.color}1f`,
            }"
            class="flex size-7 items-center justify-center rounded-lg"
          >
            <span
              :style="{ backgroundColor: QUADRANT_META[q]?.color }"
              class="size-2.5 rounded-full"
            />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ quadrantCounts[q] ?? 0 }}
        </div>
      </div>
    </div>

    <!-- 散点图卡片 -->
    <div
      class="border-border/70 bg-card relative mb-4 overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.matrix') }}
        </span>
      </div>
      <div class="p-4">
        <div
          v-show="!loading && !hasData"
          class="flex h-[360px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <div v-show="loading || hasData" class="h-[420px] w-full">
          <EchartsUI ref="chartRef" height="100%" width="100%" />
        </div>
      </div>
    </div>

    <!-- 象限明细表 -->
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
          :data="rows"
          :row-config="{ keyField: 'label' }"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column :min-width="160" :title="activeDimLabel" field="label" />
          <vxe-column :title="$t('page.analytics.users')" :width="120" align="right" field="x" />
          <vxe-column :title="$t('page.analytics.frequency')" :width="120" align="right" field="y" />
          <vxe-column :min-width="140" :title="$t('page.analytics.stage')" field="quadrantLabel">
            <template #default="{ row }">
              <span
                :style="{
                  backgroundColor: `${row.color}1f`,
                  color: row.color,
                }"
                class="rounded px-2 py-0.5 text-xs font-medium"
              >
                {{ row.quadrantLabel }}
              </span>
            </template>
          </vxe-column>
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
