<script lang="ts" setup>
import type { ubaservicev1_ChurnResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchChurn, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const churnDays = ref(30);
const reactivationDays = ref(7);

const data = ref<ubaservicev1_ChurnResponse>();

const buckets = computed(() =>
  (data.value?.churnBuckets ?? []).map((b) => ({
    bucket: b.bucket || '-',
    userCount: Number(b.userCount ?? 0),
  })),
);
const hasChartData = computed(() => buckets.value.some((b) => b.userCount > 0));
const triggers = computed(() =>
  (data.value?.triggers ?? []).map((t, idx) => ({
    count: Number(t.count ?? 0),
    eventName: t.eventName || '-',
    pct: Number(t.percentage ?? 0) * 100,
    rank: idx + 1,
  })),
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
        data: buckets.value.map((b) => b.userCount),
        itemStyle: {
          borderRadius: [6, 6, 0, 0],
          color: {
            colorStops: [
              { color: '#f43f5e', offset: 0 },
              { color: '#fb718588', offset: 1 },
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
          position: 'top',
          show: true,
        },
        name: $t('page.analytics.churnedUsers'),
        showBackground: true,
        type: 'bar',
      },
    ],
    tooltip: {
      axisPointer: {
        shadowStyle: {
          color: dark ? 'rgba(244,63,94,0.06)' : 'rgba(244,63,94,0.05)',
        },
        type: 'shadow',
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
      data: buckets.value.map((b) => b.bucket),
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
  if (!hasChartData.value) return;
  await nextTick();
  renderEcharts(chartOption.value as any, true);
}

async function load() {
  loading.value = true;
  try {
    data.value = await fetchChurn({
      churnDays: churnDays.value,
      reactivationDays: reactivationDays.value,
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
  if (triggers.value.length === 0 && buckets.value.length === 0) return;
  exportCsv(
    'churn-analysis',
    ['bucket', 'userCount'],
    buckets.value.map((b) => [b.bucket, b.userCount]),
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
          <IconifyIcon class="size-5" icon="lucide:user-minus" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.churn') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs tabular-nums">
            {{ $t('page.analytics.churnDays') }} {{ churnDays }}
            {{ $t('page.analytics.days') }} ·
            {{ $t('page.analytics.reactivationDays') }} {{ reactivationDays }}
            {{ $t('page.analytics.days') }}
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
        <a-button :disabled="!data" @click="handleExport">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:download" />
          </template>
          {{ $t('page.analytics.exportCsv') }}
        </a-button>
      </div>
    </div>

    <!-- 参数栏 -->
    <div
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center gap-4 rounded-xl border px-4 py-3 shadow-sm"
    >
      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.analytics.churnDays') }}
        </span>
        <a-input-number v-model:value="churnDays" :min="1" class="w-24" size="small" />
        <span class="text-muted-foreground text-xs">{{ $t('page.analytics.days') }}</span>
      </div>
      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.analytics.reactivationDays') }}
        </span>
        <a-input-number v-model:value="reactivationDays" :min="1" class="w-24" size="small" />
        <span class="text-muted-foreground text-xs">{{ $t('page.analytics.days') }}</span>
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
            {{ $t('page.analytics.churnedUsers') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-rose-500/10 text-rose-500 dark:bg-rose-500/15 dark:text-rose-400"
          >
            <IconifyIcon class="size-4" icon="lucide:user-minus" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(data?.churnedUsers ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.reactivatedUsers') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:user-check" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(data?.reactivatedUsers ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.reactivationRate') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:percent" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ (Number(data?.reactivationRate ?? 0) * 100).toFixed(2) }}%
        </div>
      </div>
    </div>

    <!-- 流失时长分布柱状图 -->
    <div
      class="border-border/70 bg-card relative mb-4 overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.churnDurationDistribution') }}
        </span>
      </div>
      <div class="p-4">
        <div
          v-show="!loading && !hasChartData"
          class="flex h-[280px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <div v-show="loading || hasChartData" class="h-[320px] w-full">
          <EchartsUI ref="chartRef" height="100%" width="100%" />
        </div>
      </div>
    </div>

    <!-- 回流触发事件 TOP -->
    <div
      v-if="triggers.length > 0"
      class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm"
    >
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.reactivationTriggers') }}
        </span>
      </div>
      <div class="p-3">
        <vxe-table
          :column-config="{ resizable: true }"
          :data="triggers"
          :row-config="{ keyField: 'eventName' }"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column
            :title="$t('page.analytics.index')"
            :width="64"
            align="center"
            field="rank"
          />
          <vxe-column :min-width="160" :title="$t('page.analytics.eventName')" field="eventName" />
          <vxe-column
            :title="$t('page.analytics.count')"
            :width="110"
            align="right"
            field="count"
          />
          <vxe-column
            :title="$t('page.analytics.percentage')"
            :width="150"
            align="right"
          >
            <template #default="{ row }">
              <div class="flex items-center justify-end gap-2">
                <div class="bg-muted/40 h-1.5 w-16 overflow-hidden rounded-full">
                  <div
                    :style="{ width: `${Math.min(row.pct, 100)}%` }"
                    class="h-full rounded-full bg-emerald-500"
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
