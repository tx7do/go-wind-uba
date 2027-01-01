<script lang="ts" setup>
import type { ubaservicev1_PathSankeyResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchPathSankey, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const topN = ref(20);
const topNPresets = [10, 20, 50];

const data = ref<ubaservicev1_PathSankeyResponse>();

const rows = computed(() => {
  return (data.value?.paths ?? []).map((p, idx) => {
    const seq = p.eventSequence ?? '';
    const steps = seq
      .split(/\s*(?:→|->)\s*/)
      .map((s) => s.trim())
      .filter(Boolean);
    return {
      conversionPct: Number(p.conversionRate ?? 0) * 100,
      eventSequence: seq,
      rank: idx + 1,
      steps,
      supportCount: Number(p.supportCount ?? 0),
      uniqueUsers: Number(p.uniqueUsers ?? 0),
    };
  });
});

const hasData = computed(() => rows.value.length > 0);
const totalSupport = computed(() =>
  rows.value.reduce((acc, r) => acc + r.supportCount, 0),
);
const topSupport = computed(() => rows.value[0]?.supportCount ?? 0);

const EVENT_COLORS: Record<string, string> = {
  add_to_cart: '#06b6d4',
  app_launch: '#3b82f6',
  click: '#8b5cf6',
  pay_success: '#10b981',
  search: '#f59e0b',
  share: '#ec4899',
  submit_order: '#14b8a6',
  view_home: '#2563eb',
  view_product: '#6366f1',
};

function stepColor(name: string): string {
  return EVENT_COLORS[name] ?? '#64748b';
}

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const chartOption = computed(() => {
  const dark = isDark.value;
  const topRows = rows.value.slice(0, 12);
  const axisColor = dark ? '#94a3b8' : '#64748b';
  const labelColor = dark ? '#cbd5e1' : '#334155';
  const splitColor = dark
    ? 'rgba(148, 163, 184, 0.10)'
    : 'rgba(15, 23, 42, 0.06)';

  return {
    animationDuration: 450,
    animationEasing: 'cubicOut',
    grid: {
      bottom: 24,
      containLabel: true,
      left: 16,
      right: 40,
      top: 16,
    },
    series: [
      {
        backgroundStyle: {
          borderRadius: [0, 6, 6, 0],
          color: dark
            ? 'rgba(148, 163, 184, 0.05)'
            : 'rgba(15, 23, 42, 0.03)',
        },
        barMaxWidth: 20,
        data: topRows.map((r) => ({
          fullSeq: r.eventSequence,
          users: r.uniqueUsers,
          value: r.supportCount,
        })),
        itemStyle: {
          borderRadius: [0, 6, 6, 0],
          color: {
            colorStops: [
              { color: '#2563eb', offset: 0 },
              { color: '#38bdf8', offset: 1 },
            ],
            type: 'linear',
            x: 0,
            x2: 1,
            y: 0,
            y2: 0,
          },
        },
        label: {
          color: labelColor,
          fontSize: 11,
          fontWeight: 600,
          position: 'right',
          show: true,
        },
        showBackground: true,
        type: 'bar',
      },
    ],
    tooltip: {
      axisPointer: {
        shadowStyle: {
          color: dark ? 'rgba(59,130,246,0.06)' : 'rgba(59,130,246,0.05)',
        },
        type: 'shadow',
      },
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      extraCssText: dark
        ? 'max-width:420px;white-space:normal;box-shadow:0 12px 28px rgba(0,0,0,0.45);border-radius:8px;padding:10px 12px;'
        : 'max-width:420px;white-space:normal;box-shadow:0 12px 28px rgba(15,23,42,0.10);border-radius:8px;padding:10px 12px;',
      formatter: (params: any) => {
        const list = Array.isArray(params) ? params : [params];
        const p = list[0];
        if (!p) return '';
        return `<div style="font-size:12px;line-height:1.6;">
          <div style="font-weight:600;margin-bottom:4px;word-break:break-word;">${p.data.fullSeq}</div>
          <div>${$t('page.analytics.supportCount')}: <b style="font-variant-numeric:tabular-nums;">${Number(p.value ?? 0).toLocaleString()}</b></div>
          <div>${$t('page.analytics.uniqueUsers')}: <b style="font-variant-numeric:tabular-nums;">${Number(p.data.users ?? 0).toLocaleString()}</b></div>
        </div>`;
      },
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: { color: axisColor, fontSize: 11 },
      minInterval: 1,
      splitLine: { lineStyle: { color: splitColor, type: 'dashed' } },
      type: 'value',
    },
    yAxis: {
      axisLabel: {
        color: axisColor,
        fontSize: 11,
        overflow: 'truncate',
        width: 240,
      },
      axisLine: { show: false },
      axisTick: { show: false },
      data: topRows.map((r) => r.eventSequence),
      inverse: true,
      type: 'category',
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
    data.value = await fetchPathSankey({
      timeRange: range.value,
      topN: topN.value,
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
    'conversion-paths',
    ['rank', 'eventSequence', 'supportCount', 'uniqueUsers', 'conversionRate'],
    rows.value.map((r) => [
      r.rank,
      r.eventSequence,
      r.supportCount,
      r.uniqueUsers,
      r.conversionPct.toFixed(2),
    ]),
  );
}

function onToolbarChange(payload: { endMs: number; startMs: number }) {
  range.value = { endMs: payload.endMs, startMs: payload.startMs };
  void load();
}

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
          <IconifyIcon class="size-5" icon="lucide:share-2" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.pathSankey') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ $t('page.analytics.topN') }} {{ topN }}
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

    <!-- 参数栏 -->
    <div
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center gap-3 rounded-xl border px-4 py-3 shadow-sm"
    >
      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.analytics.topN') }}
        </span>
        <div
          class="border-border/70 bg-muted/40 inline-flex items-center rounded-lg border p-0.5"
        >
          <button
            v-for="n in topNPresets"
            :key="n"
            :class="
              topN === n
                ? 'bg-primary text-primary-foreground shadow-sm'
                : 'text-muted-foreground hover:text-foreground'
            "
            class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium tabular-nums transition-all"
            type="button"
            @click="
              topN = n;
              load();
            "
          >
            {{ n }}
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

    <!-- 3 KPI 卡片 -->
    <div class="mb-4 grid grid-cols-1 gap-3.5 sm:grid-cols-3">
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.pathSankey') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:git-branch" />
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
            {{ $t('page.analytics.supportCount') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:sigma" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ totalSupport.toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            TOP 1 ({{ $t('page.analytics.supportCount') }})
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:crown" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ topSupport.toLocaleString() }}
        </div>
      </div>
    </div>

    <!-- 频次条形图卡片 -->
    <div
      class="border-border/70 bg-card relative mb-4 overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.pathSankey') }}
        </span>
      </div>
      <div class="p-4">
        <div
          v-show="!loading && !hasData"
          class="flex h-[280px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <div v-show="loading || hasData" class="h-[360px] w-full">
          <EchartsUI ref="chartRef" height="100%" width="100%" />
        </div>
      </div>
    </div>

    <!-- 路径明细表（彩色步骤标签） -->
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
          :row-config="{ keyField: 'eventSequence' }"
          border="inner"
          round
          show-overflow="tooltip"
          size="small"
        >
          <vxe-column
            :title="$t('page.analytics.index')"
            :width="60"
            align="center"
            field="rank"
          />
          <vxe-column
            :min-width="320"
            :title="$t('page.analytics.eventSequence')"
            field="eventSequence"
          >
            <template #default="{ row }">
              <div class="flex flex-wrap items-center gap-1 py-0.5">
                <template v-for="(step, idx) in row.steps" :key="`${idx}-${step}`">
                  <span
                    :style="{
                      backgroundColor: `${stepColor(step)}1f`,
                      color: stepColor(step),
                    }"
                    class="rounded px-1.5 py-0.5 text-[11px] font-medium"
                  >
                    {{ step }}
                  </span>
                  <IconifyIcon
                    v-if="idx < row.steps.length - 1"
                    class="text-muted-foreground size-3 shrink-0 opacity-60"
                    icon="lucide:arrow-right"
                  />
                </template>
              </div>
            </template>
          </vxe-column>
          <vxe-column
            :title="$t('page.analytics.supportCount')"
            :width="110"
            align="right"
            field="supportCount"
          />
          <vxe-column
            :title="$t('page.analytics.uniqueUsers')"
            :width="110"
            align="right"
            field="uniqueUsers"
          />
          <vxe-column
            :title="$t('page.analytics.conversionRate')"
            :width="110"
            align="right"
          >
            <template #default="{ row }">
              <span class="font-medium tabular-nums">
                {{ row.conversionPct.toFixed(2) }}%
              </span>
            </template>
          </vxe-column>
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
