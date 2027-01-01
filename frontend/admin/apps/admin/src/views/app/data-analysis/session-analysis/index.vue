<script lang="ts" setup>
import type { ubaservicev1_SessionAnalysisResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchSessionAnalysis, lastDaysRange } from '#/api';
import { $t } from '#/locales';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(30));
const loading = ref(false);
const data = ref<ubaservicev1_SessionAnalysisResponse>();

const avgDur = computed(() => Number(data.value?.avgDurationSec ?? 0));
const p50Dur = computed(() => Number(data.value?.p50DurationSec ?? 0));
const p90Dur = computed(() => Number(data.value?.p90DurationSec ?? 0));
const bouncePct = computed(() => Number(data.value?.bounceRate ?? 0) * 100);
const hasData = computed(() => Number(data.value?.sessionCount ?? 0) > 0);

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

  const items = [
    {
      color: '#10b981',
      name: $t('page.analytics.p50DurationSec'),
      value: p50Dur.value,
    },
    {
      color: '#3b82f6',
      name: $t('page.analytics.avgDurationSec'),
      value: avgDur.value,
    },
    {
      color: '#8b5cf6',
      name: $t('page.analytics.p90DurationSec'),
      value: p90Dur.value,
    },
  ];

  return {
    animationDuration: 450,
    animationEasing: 'cubicOut',
    grid: {
      bottom: 24,
      containLabel: true,
      left: 16,
      right: 48,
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
        barMaxWidth: 28,
        data: items.map((it) => ({
          itemStyle: {
            borderRadius: [0, 6, 6, 0],
            color: {
              colorStops: [
                { color: it.color, offset: 0 },
                { color: `${it.color}aa`, offset: 1 },
              ],
              type: 'linear',
              x: 0,
              x2: 1,
              y: 0,
              y2: 0,
            },
          },
          name: it.name,
          value: it.value,
        })),
        label: {
          color: labelColor,
          fontSize: 12,
          fontWeight: 600,
          formatter: (p: any) => `${Number(p.value ?? 0).toFixed(2)}s`,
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
        ? 'box-shadow: 0 12px 28px rgba(0,0,0,0.45); border-radius: 8px; padding: 10px 12px;'
        : 'box-shadow: 0 12px 28px rgba(15,23,42,0.10); border-radius: 8px; padding: 10px 12px;',
      formatter: (params: any) => {
        const list = Array.isArray(params) ? params : [params];
        const p = list[0];
        if (!p) return '';
        return `<div style="font-size:12px;"><b>${p.name}</b>: ${Number(p.value ?? 0).toFixed(2)}s</div>`;
      },
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: { color: axisColor, fontSize: 11, formatter: '{value}s' },
      splitLine: { lineStyle: { color: splitColor, type: 'dashed' } },
      type: 'value',
    },
    yAxis: {
      axisLabel: { color: axisColor, fontSize: 12 },
      axisLine: { lineStyle: { color: axisLineColor } },
      axisTick: { show: false },
      data: items.map((it) => it.name),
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
    data.value = await fetchSessionAnalysis({ timeRange: range.value });
  } catch {
    data.value = undefined;
  } finally {
    loading.value = false;
    void syncChart();
  }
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
          <IconifyIcon class="size-5" icon="lucide:waypoints" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.sessionAnalysis') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ $t('page.analytics.avgDurationSec') }} ·
            {{ $t('page.analytics.bounceRate') }} ·
            {{ $t('page.analytics.avgDepth') }}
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
      </div>
    </div>

    <!-- 4 张核心 KPI 卡片 -->
    <div class="mb-4 grid grid-cols-2 gap-3.5 md:grid-cols-4">
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.sessionCount') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:layers" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(data?.sessionCount ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.uniqueUsers') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:users" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(data?.uniqueUsers ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.bounceRate') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-amber-500/10 text-amber-500 dark:bg-amber-500/15 dark:text-amber-400"
          >
            <IconifyIcon class="size-4" icon="lucide:corner-up-left" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ bouncePct.toFixed(2) }}%
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.avgDepth') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:activity" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(data?.avgDepth ?? 0).toFixed(2) }}
        </div>
      </div>
    </div>

    <!-- 3 张时长分位卡片 + 横向对比图 -->
    <div class="mb-4 grid grid-cols-1 gap-3.5 sm:grid-cols-3">
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.p50DurationSec') }}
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
          {{ p50Dur.toFixed(2) }}<span class="text-muted-foreground ml-1 text-sm font-normal">s</span>
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.avgDurationSec') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-3.5" icon="lucide:timer" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ avgDur.toFixed(2) }}<span class="text-muted-foreground ml-1 text-sm font-normal">s</span>
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.p90DurationSec') }}
          </span>
          <span
            class="flex size-7 items-center justify-center rounded-lg bg-violet-500/10 text-violet-500 dark:bg-violet-500/15 dark:text-violet-400"
          >
            <IconifyIcon class="size-3.5" icon="lucide:flame" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ p90Dur.toFixed(2) }}<span class="text-muted-foreground ml-1 text-sm font-normal">s</span>
        </div>
      </div>
    </div>

    <div
      class="border-border/70 bg-card relative overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.avgDurationSec') }} / P50 / P90
        </span>
      </div>
      <div class="p-4">
        <div
          v-show="!loading && !hasData"
          class="flex h-[220px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <div v-show="loading || hasData" class="h-[240px] w-full">
          <EchartsUI ref="chartRef" height="100%" width="100%" />
        </div>
      </div>
    </div>
  </Page>
</template>
