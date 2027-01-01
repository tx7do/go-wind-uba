<script lang="ts" setup>
import type { ubaservicev1_EconomyResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchEconomy, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const currency = ref('');

const data = ref<ubaservicev1_EconomyResponse>();

const rows = computed(() =>
  (data.value?.currencies ?? []).map((c) => {
    const source = Number(c.source ?? 0);
    const sink = Number(c.sink ?? 0);
    const net = Number(c.net ?? source - sink);
    return {
      currency: c.currency || '-',
      net,
      sink,
      source,
    };
  }),
);
const hasData = computed(() => rows.value.length > 0);
const totalSource = computed(() =>
  rows.value.reduce((acc, r) => acc + r.source, 0),
);
const totalSink = computed(() =>
  rows.value.reduce((acc, r) => acc + r.sink, 0),
);

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const chartOption = computed(() => {
  const dark = isDark.value;
  const axisColor = dark ? '#94a3b8' : '#64748b';
  const splitColor = dark
    ? 'rgba(148, 163, 184, 0.10)'
    : 'rgba(15, 23, 42, 0.06)';
  const axisLineColor = dark ? '#263349' : '#e2e8f0';

  return {
    animationDuration: 450,
    grid: { bottom: 42, containLabel: true, left: 16, right: 20, top: 24 },
    legend: {
      bottom: 0,
      icon: 'circle',
      itemGap: 20,
      itemHeight: 8,
      itemWidth: 8,
      left: 'center',
      textStyle: { color: axisColor, fontSize: 12 },
    },
    series: [
      {
        barMaxWidth: 32,
        data: rows.value.map((r) => r.source),
        itemStyle: { borderRadius: [5, 5, 0, 0], color: '#10b981' },
        name: $t('page.analytics.source'),
        type: 'bar',
      },
      {
        barMaxWidth: 32,
        data: rows.value.map((r) => r.sink),
        itemStyle: { borderRadius: [5, 5, 0, 0], color: '#f43f5e' },
        name: $t('page.analytics.sink'),
        type: 'bar',
      },
    ],
    tooltip: {
      axisPointer: { type: 'shadow' },
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: { color: axisColor, fontSize: 12, margin: 12 },
      axisLine: { lineStyle: { color: axisLineColor } },
      axisTick: { show: false },
      data: rows.value.map((r) => r.currency),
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
    data.value = await fetchEconomy({
      currency: currency.value.trim() || undefined,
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
    'economy-analysis',
    ['currency', 'source', 'sink', 'net'],
    rows.value.map((r) => [
      r.currency,
      r.source.toFixed(2),
      r.sink.toFixed(2),
      r.net.toFixed(2),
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
          <IconifyIcon class="size-5" icon="lucide:coins" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.economy') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ $t('page.analytics.source') }} · {{ $t('page.analytics.sink') }} ·
            {{ $t('page.analytics.net') }}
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
          {{ $t('page.analytics.currencyFilter') }}
        </span>
        <a-input
          v-model:value="currency"
          :placeholder="$t('page.analytics.currencyPlaceholder')"
          allow-clear
          class="w-56"
          size="small"
          @press-enter="load"
        />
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
            {{ $t('page.analytics.currencyCol') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:coins" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ rows.length }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.source') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:arrow-up-right" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ totalSource.toLocaleString(undefined, { maximumFractionDigits: 2 }) }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.sink') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-rose-500/10 text-rose-500 dark:bg-rose-500/15 dark:text-rose-400"
          >
            <IconifyIcon class="size-4" icon="lucide:arrow-down-right" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ totalSink.toLocaleString(undefined, { maximumFractionDigits: 2 }) }}
        </div>
      </div>
    </div>

    <!-- 产出 vs 消耗柱状图 -->
    <div
      class="border-border/70 bg-card relative mb-4 overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.source') }} / {{ $t('page.analytics.sink') }}
        </span>
      </div>
      <div class="p-4">
        <div
          v-show="!loading && !hasData"
          class="flex h-[240px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <div v-show="loading || hasData" class="h-[300px] w-full">
          <EchartsUI ref="chartRef" height="100%" width="100%" />
        </div>
      </div>
    </div>

    <!-- 代币明细表 -->
    <div
      v-if="hasData"
      class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm"
    >
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.economyDetailTitle') }}
        </span>
      </div>
      <div class="p-3">
        <vxe-table
          :column-config="{ resizable: true }"
          :data="rows"
          :row-config="{ keyField: 'currency' }"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column :min-width="140" :title="$t('page.analytics.currencyCol')" field="currency" />
          <vxe-column :title="$t('page.analytics.source')" :width="140" align="right">
            <template #default="{ row }">
              <span class="font-medium text-emerald-500 tabular-nums">
                +{{ row.source.toFixed(2) }}
              </span>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.sink')" :width="140" align="right">
            <template #default="{ row }">
              <span class="font-medium text-rose-500 tabular-nums">
                -{{ row.sink.toFixed(2) }}
              </span>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.net')" :width="180" align="right">
            <template #default="{ row }">
              <span
                :class="row.net > 0 ? 'bg-rose-500/10 text-rose-400' : 'bg-emerald-500/10 text-emerald-400'"
                class="rounded px-2 py-0.5 text-xs font-medium tabular-nums"
              >
                {{ row.net > 0 ? '+' : '' }}{{ row.net.toFixed(2) }}
                {{ row.net > 0 ? $t('page.analytics.inflation') : $t('page.analytics.deflation') }}
              </span>
            </template>
          </vxe-column>
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
