<script lang="ts" setup>
import type { ubaservicev1_DistributionResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchDistribution, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';
import { useEventOptions } from '../components/use-event-options';

const { isDark } = usePreferences();
const { eventOptions } = useEventOptions();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const eventName = ref('app_launch');

const data = ref<ubaservicev1_DistributionResponse>();

const rows = computed(() => {
  const buckets = data.value?.buckets ?? [];
  return buckets.map((b, idx) => ({
    bucket: b.bucket || '-',
    count: Number(b.count ?? 0),
    pct: Number(b.percentage ?? 0) * 100,
    rank: idx + 1,
  }));
});

const hasData = computed(() => rows.value.some((r) => r.count > 0));
const summary = computed(() => data.value?.summary);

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

  return {
    animationDuration: 450,
    animationEasing: 'cubicOut',
    grid: {
      bottom: 28,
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
        data: rows.value.map((r) => r.count),
        itemStyle: {
          borderRadius: [6, 6, 0, 0],
          color: {
            colorStops: [
              { color: '#06b6d4', offset: 0 },
              { color: '#2563eb', offset: 1 },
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
          fontWeight: 600,
          formatter: (p: any) =>
            Number(p.value) > 0 ? Number(p.value).toLocaleString() : '',
          position: 'top',
          show: true,
        },
        name: $t('page.analytics.count'),
        showBackground: true,
        type: 'bar',
      },
    ],
    tooltip: {
      axisPointer: {
        shadowStyle: {
          color: dark ? 'rgba(6,182,212,0.06)' : 'rgba(6,182,212,0.05)',
        },
        type: 'shadow',
      },
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      extraCssText: dark
        ? 'box-shadow: 0 12px 28px rgba(0,0,0,0.45); border-radius: 8px; padding: 10px 12px;'
        : 'box-shadow: 0 12px 28px rgba(15,23,42,0.10); border-radius: 8px; padding: 10px 12px;',
      formatter: (params: any) => {
        const list = Array.isArray(params) ? params : [params];
        const p = list[0];
        if (!p) return '';
        const row = rows.value[p.dataIndex];
        const pct = row ? row.pct.toFixed(2) : '0.00';
        return `<div style="font-size:12px;line-height:1.6;">
          <div style="font-weight:600;margin-bottom:4px;">${p.name}</div>
          <div>${$t('page.analytics.count')}: <b style="font-variant-numeric:tabular-nums;">${Number(p.value ?? 0).toLocaleString()}</b></div>
          <div>${$t('page.analytics.percentage')}: <b style="font-variant-numeric:tabular-nums;">${pct}%</b></div>
        </div>`;
      },
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: { color: axisColor, fontSize: 11, margin: 12 },
      axisLine: { lineStyle: { color: axisLineColor } },
      axisTick: { show: false },
      data: rows.value.map((r) => r.bucket),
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

async function syncChart() {
  if (!hasData.value) return;
  await nextTick();
  renderEcharts(chartOption.value as any, true);
}

async function load() {
  const ev = (eventName.value || '').trim();
  if (!ev) return;
  loading.value = true;
  try {
    data.value = await fetchDistribution({
      eventName: ev,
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
    `distribution-${eventName.value}`,
    ['bucket', 'count', 'percentage'],
    rows.value.map((r) => [r.bucket, r.count, r.pct.toFixed(2)]),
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
          <IconifyIcon class="size-5" icon="lucide:bar-chart-big" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.distribution') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ eventName }}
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
          {{ $t('page.analytics.eventName') }}
        </span>
        <a-select
          v-model:value="eventName"
          :options="eventOptions"
          :placeholder="$t('page.analytics.stepInputPlaceholder')"
          class="w-60"
          option-filter-prop="label"
          show-search
          size="small"
          @change="load"
        />
      </div>
      <a-button :loading="loading" size="small" type="primary" @click="load">
        <template #icon>
          <IconifyIcon class="size-3.5" icon="lucide:play" />
        </template>
        {{ $t('page.analytics.runAnalysis') }}
      </a-button>
    </div>

    <!-- 5 张分位数 KPI 卡片 -->
    <div class="mb-4 grid grid-cols-2 gap-3.5 md:grid-cols-5">
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.count') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-3.5" icon="lucide:hash" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(summary?.count ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.avgSec') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-3.5" icon="lucide:timer" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(summary?.avgSec ?? 0).toFixed(2) }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.p50Sec') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-3.5" icon="lucide:gauge" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(summary?.p50Sec ?? 0).toFixed(2) }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.p90Sec') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-violet-500/10 text-violet-500 dark:bg-violet-500/15 dark:text-violet-400"
          >
            <IconifyIcon class="size-3.5" icon="lucide:activity" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(summary?.p90Sec ?? 0).toFixed(2) }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.maxSec') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-amber-500/10 text-amber-500 dark:bg-amber-500/15 dark:text-amber-400"
          >
            <IconifyIcon class="size-3.5" icon="lucide:flame" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(summary?.maxSec ?? 0).toFixed(2) }}
        </div>
      </div>
    </div>

    <!-- 分桶直方图卡片 -->
    <div
      class="border-border/70 bg-card relative mb-4 overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.distribution') }}
        </span>
      </div>
      <div class="p-4">
        <div
          v-show="!loading && !hasData"
          class="flex h-[320px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <div v-show="loading || hasData" class="h-[340px] w-full">
          <EchartsUI ref="chartRef" height="100%" width="100%" />
        </div>
      </div>
    </div>

    <!-- 分桶明细表 -->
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
          :row-config="{ keyField: 'bucket' }"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column
            :title="$t('page.analytics.index')"
            :width="70"
            align="center"
            field="rank"
          />
          <vxe-column :min-width="160" :title="$t('page.analytics.distribution')" field="bucket" />
          <vxe-column
            :title="$t('page.analytics.count')"
            :width="120"
            align="right"
            field="count"
          />
          <vxe-column
            :title="$t('page.analytics.percentage')"
            :width="160"
            align="right"
          >
            <template #default="{ row }">
              <div class="flex items-center justify-end gap-2">
                <div class="bg-muted/40 h-1.5 w-16 overflow-hidden rounded-full">
                  <div
                    :style="{ width: `${Math.min(row.pct, 100)}%` }"
                    class="h-full rounded-full bg-cyan-500"
                  />
                </div>
                <span class="text-muted-foreground w-12 text-right text-xs tabular-nums">
                  {{ row.pct.toFixed(1) }}%
                </span>
              </div>
            </template>
          </vxe-column>
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
