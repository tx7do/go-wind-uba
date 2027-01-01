<script lang="ts" setup>
import type { ubaservicev1_NewVsOldResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchNewVsOld, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const newUserDays = ref(7);
const dayPresets = [3, 7, 14, 30];

const data = ref<ubaservicev1_NewVsOldResponse>();

const rows = computed(() =>
  (data.value?.segments ?? []).map((s) => ({
    eventCount: Number(s.eventCount ?? 0),
    isNew: s.userType === 'new',
    label:
      s.userType === 'new'
        ? $t('page.analytics.newUser')
        : $t('page.analytics.oldUser'),
    payRatePct: Number(s.payRate ?? 0) * 100,
    payUsers: Number(s.payUsers ?? 0),
    userCount: Number(s.userCount ?? 0),
    userType: s.userType || '',
  })),
);

const newSeg = computed(
  () =>
    rows.value.find((r) => r.isNew) ?? {
      eventCount: 0,
      payRatePct: 0,
      payUsers: 0,
      userCount: 0,
    },
);
const oldSeg = computed(
  () =>
    rows.value.find((r) => !r.isNew) ?? {
      eventCount: 0,
      payRatePct: 0,
      payUsers: 0,
      userCount: 0,
    },
);
const hasData = computed(() => rows.value.length > 0);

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

  const categories = [
    $t('page.analytics.userCount'),
    $t('page.analytics.eventCount'),
    $t('page.analytics.payUsers'),
  ];

  return {
    animationDuration: 450,
    grid: {
      bottom: 42,
      containLabel: true,
      left: 16,
      right: 20,
      top: 28,
    },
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
        barMaxWidth: 36,
        data: [
          newSeg.value.userCount,
          newSeg.value.eventCount,
          newSeg.value.payUsers,
        ],
        itemStyle: {
          borderRadius: [6, 6, 0, 0],
          color: {
            colorStops: [
              { color: '#10b981', offset: 0 },
              { color: '#10b98188', offset: 1 },
            ],
            type: 'linear',
            x: 0,
            x2: 0,
            y: 0,
            y2: 1,
          },
        },
        label: { color: labelColor, fontSize: 11, fontWeight: 600, position: 'top', show: true },
        name: $t('page.analytics.newUser'),
        type: 'bar',
      },
      {
        barMaxWidth: 36,
        data: [
          oldSeg.value.userCount,
          oldSeg.value.eventCount,
          oldSeg.value.payUsers,
        ],
        itemStyle: {
          borderRadius: [6, 6, 0, 0],
          color: {
            colorStops: [
              { color: '#3b82f6', offset: 0 },
              { color: '#3b82f688', offset: 1 },
            ],
            type: 'linear',
            x: 0,
            x2: 0,
            y: 0,
            y2: 1,
          },
        },
        label: { color: labelColor, fontSize: 11, fontWeight: 600, position: 'top', show: true },
        name: $t('page.analytics.oldUser'),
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
      data: categories,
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
  loading.value = true;
  try {
    data.value = await fetchNewVsOld({
      newUserDays: newUserDays.value,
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
    'new-vs-old-users',
    ['userType', 'userCount', 'eventCount', 'payUsers', 'payRatePct'],
    rows.value.map((r) => [
      r.label,
      r.userCount,
      r.eventCount,
      r.payUsers,
      r.payRatePct.toFixed(2),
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
          <IconifyIcon class="size-5" icon="lucide:users-round" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.newVsOld') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs tabular-nums">
            {{ $t('page.analytics.newUserDays') }} {{ newUserDays }}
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
      <span class="text-muted-foreground text-xs font-medium">
        {{ $t('page.analytics.newUserDays') }}
      </span>
      <div
        class="border-border/70 bg-muted/40 inline-flex items-center rounded-lg border p-0.5"
      >
        <button
          v-for="d in dayPresets"
          :key="d"
          :class="
            newUserDays === d
              ? 'bg-primary text-primary-foreground shadow-sm'
              : 'text-muted-foreground hover:text-foreground'
          "
          class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium tabular-nums transition-all"
          type="button"
          @click="
            newUserDays = d;
            load();
          "
        >
          {{ d }} {{ $t('page.analytics.days') }}
        </button>
      </div>
      <a-button :loading="loading" size="small" type="primary" @click="load">
        <template #icon>
          <IconifyIcon class="size-3.5" icon="lucide:play" />
        </template>
        {{ $t('page.analytics.runAnalysis') }}
      </a-button>
    </div>

    <!-- 新老对比双卡片 -->
    <div class="mb-4 grid grid-cols-1 gap-4 md:grid-cols-2">
      <div class="border-border/70 bg-card rounded-xl border p-5 shadow-sm">
        <div class="flex items-center justify-between">
          <div class="flex items-center gap-2">
            <span class="size-2.5 rounded-full bg-emerald-500" />
            <span class="text-foreground text-sm font-semibold">
              {{ $t('page.analytics.newUser') }}
            </span>
          </div>
          <span
            class="rounded bg-emerald-500/10 px-2 py-0.5 text-xs font-medium text-emerald-500 tabular-nums"
          >
            {{ $t('page.analytics.payRate') }}: {{ newSeg.payRatePct.toFixed(2) }}%
          </span>
        </div>
        <div class="mt-4 grid grid-cols-3 gap-3">
          <div>
            <div class="text-muted-foreground text-[11px]">{{ $t('page.analytics.userCount') }}</div>
            <div class="text-foreground mt-1 text-2xl font-semibold tabular-nums">
              {{ newSeg.userCount.toLocaleString() }}
            </div>
          </div>
          <div>
            <div class="text-muted-foreground text-[11px]">{{ $t('page.analytics.eventCount') }}</div>
            <div class="text-foreground mt-1 text-2xl font-semibold tabular-nums">
              {{ newSeg.eventCount.toLocaleString() }}
            </div>
          </div>
          <div>
            <div class="text-muted-foreground text-[11px]">{{ $t('page.analytics.payUsers') }}</div>
            <div class="text-foreground mt-1 text-2xl font-semibold tabular-nums">
              {{ newSeg.payUsers.toLocaleString() }}
            </div>
          </div>
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-5 shadow-sm">
        <div class="flex items-center justify-between">
          <div class="flex items-center gap-2">
            <span class="size-2.5 rounded-full bg-blue-500" />
            <span class="text-foreground text-sm font-semibold">
              {{ $t('page.analytics.oldUser') }}
            </span>
          </div>
          <span
            class="rounded bg-blue-500/10 px-2 py-0.5 text-xs font-medium text-blue-500 tabular-nums"
          >
            {{ $t('page.analytics.payRate') }}: {{ oldSeg.payRatePct.toFixed(2) }}%
          </span>
        </div>
        <div class="mt-4 grid grid-cols-3 gap-3">
          <div>
            <div class="text-muted-foreground text-[11px]">{{ $t('page.analytics.userCount') }}</div>
            <div class="text-foreground mt-1 text-2xl font-semibold tabular-nums">
              {{ oldSeg.userCount.toLocaleString() }}
            </div>
          </div>
          <div>
            <div class="text-muted-foreground text-[11px]">{{ $t('page.analytics.eventCount') }}</div>
            <div class="text-foreground mt-1 text-2xl font-semibold tabular-nums">
              {{ oldSeg.eventCount.toLocaleString() }}
            </div>
          </div>
          <div>
            <div class="text-muted-foreground text-[11px]">{{ $t('page.analytics.payUsers') }}</div>
            <div class="text-foreground mt-1 text-2xl font-semibold tabular-nums">
              {{ oldSeg.payUsers.toLocaleString() }}
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- 对比柱状图 -->
    <div
      class="border-border/70 bg-card relative mb-4 overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.newVsOld') }}
        </span>
      </div>
      <div class="p-4">
        <div
          v-show="!loading && !hasData"
          class="flex h-[260px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <div v-show="loading || hasData" class="h-[300px] w-full">
          <EchartsUI ref="chartRef" height="100%" width="100%" />
        </div>
      </div>
    </div>

    <!-- 明细表 -->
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
          :row-config="{ keyField: 'userType' }"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column :title="$t('page.analytics.userType')" :width="130">
            <template #default="{ row }">
              <a-tag :color="row.isNew ? 'green' : 'blue'">
                {{ row.label }}
              </a-tag>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.userCount')" align="right" field="userCount" />
          <vxe-column :title="$t('page.analytics.eventCount')" align="right" field="eventCount" />
          <vxe-column :title="$t('page.analytics.payUsers')" align="right" field="payUsers" />
          <vxe-column :title="$t('page.analytics.payRate')" :width="130" align="right">
            <template #default="{ row }">
              <span class="font-semibold tabular-nums">{{ row.payRatePct.toFixed(2) }}%</span>
            </template>
          </vxe-column>
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
