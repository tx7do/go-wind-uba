<script lang="ts" setup>
import type { ubaservicev1_LevelAnalysisResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchLevelAnalysis, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const levelId = ref('');

const data = ref<ubaservicev1_LevelAnalysisResponse>();

const rows = computed(() =>
  (data.value?.levels ?? []).map((l) => ({
    attemptCount: Number(l.attemptCount ?? 0),
    avgScore: Number(l.avgScore ?? 0),
    levelId: l.levelId || '-',
    levelName: l.levelName || l.levelId || '-',
    passRatePct: Number(l.passRate ?? 0) * 100,
    playerCount: Number(l.playerCount ?? 0),
    star3RatePct: Number(l.star3Rate ?? 0) * 100,
    stuckRatePct: Number(l.stuckRate ?? 0) * 100,
  })),
);

const hasData = computed(() => rows.value.length > 0);
const totalAttempts = computed(() =>
  rows.value.reduce((acc, r) => acc + r.attemptCount, 0),
);
const avgPassRate = computed(() =>
  rows.value.length > 0
    ? rows.value.reduce((acc, r) => acc + r.passRatePct, 0) / rows.value.length
    : 0,
);
const maxStuck = computed(() =>
  rows.value.length > 0
    ? [...rows.value].sort((a, b) => b.stuckRatePct - a.stuckRatePct)[0]
    : null,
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
        barMaxWidth: 28,
        data: rows.value.map((r) => Number(r.passRatePct.toFixed(1))),
        itemStyle: { borderRadius: [5, 5, 0, 0], color: '#10b981' },
        name: $t('page.analytics.passRate'),
        type: 'bar',
      },
      {
        barMaxWidth: 28,
        data: rows.value.map((r) => Number(r.stuckRatePct.toFixed(1))),
        itemStyle: { borderRadius: [5, 5, 0, 0], color: '#f43f5e' },
        name: $t('page.analytics.stuckRate'),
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
      axisLabel: { color: axisColor, fontSize: 11, margin: 12 },
      axisLine: { lineStyle: { color: axisLineColor } },
      axisTick: { show: false },
      data: rows.value.map((r) => r.levelName),
      type: 'category',
    },
    yAxis: {
      axisLabel: { color: axisColor, fontSize: 11, formatter: '{value}%' },
      max: 100,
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
    data.value = await fetchLevelAnalysis({
      levelId: levelId.value.trim() || undefined,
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
    'level-analysis',
    ['levelId', 'levelName', 'attempts', 'players', 'passRate', 'stuckRate', 'avgScore', 'star3Rate'],
    rows.value.map((r) => [
      r.levelId,
      r.levelName,
      r.attemptCount,
      r.playerCount,
      r.passRatePct.toFixed(1),
      r.stuckRatePct.toFixed(1),
      r.avgScore.toFixed(1),
      r.star3RatePct.toFixed(1),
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
          <IconifyIcon class="size-5" icon="lucide:flag" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.levelAnalysis') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ levelId || $t('page.analytics.allEvents') }}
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
          {{ $t('page.analytics.levelId') }}
        </span>
        <a-input
          v-model:value="levelId"
          :placeholder="$t('page.analytics.levelIdOptional')"
          allow-clear
          class="w-48"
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

    <!-- 4 张 KPI 卡片 -->
    <div class="mb-4 grid grid-cols-2 gap-3.5 md:grid-cols-4">
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.levelAnalysis') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:layers" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ rows.length }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.attemptCount') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:gamepad-2" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ totalAttempts.toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.passRate') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:check-circle-2" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ avgPassRate.toFixed(1) }}%
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.stuckRate') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-rose-500/10 text-rose-500 dark:bg-rose-500/15 dark:text-rose-400"
          >
            <IconifyIcon class="size-4" icon="lucide:triangle-alert" />
          </span>
        </div>
        <div class="mt-2 flex items-baseline justify-between gap-2">
          <span class="text-foreground truncate text-2xl font-semibold">
            {{ maxStuck?.levelName ?? '—' }}
          </span>
          <span
            v-if="maxStuck"
            class="shrink-0 text-xs font-semibold text-rose-500 tabular-nums"
          >
            {{ maxStuck.stuckRatePct.toFixed(1) }}%
          </span>
        </div>
      </div>
    </div>

    <!-- 通过率 / 卡关率对比图 -->
    <div
      class="border-border/70 bg-card relative mb-4 overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.passRate') }} / {{ $t('page.analytics.stuckRate') }}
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
          :row-config="{ keyField: 'levelId' }"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column :title="$t('page.analytics.levelId')" :width="100" field="levelId" />
          <vxe-column :min-width="140" :title="$t('page.analytics.levelName')" field="levelName" />
          <vxe-column :title="$t('page.analytics.attemptCount')" :width="100" align="right" field="attemptCount" />
          <vxe-column :title="$t('page.analytics.playerCount')" :width="100" align="right" field="playerCount" />
          <vxe-column :title="$t('page.analytics.passRate')" :width="110" align="right">
            <template #default="{ row }">
              <span class="font-medium text-emerald-500 tabular-nums">{{ row.passRatePct.toFixed(1) }}%</span>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.stuckRate')" :width="110" align="right">
            <template #default="{ row }">
              <span
                :class="row.stuckRatePct >= 50 ? 'bg-rose-500/10 text-rose-400' : 'text-muted-foreground'"
                class="rounded px-1.5 py-0.5 text-xs font-medium tabular-nums"
              >
                {{ row.stuckRatePct.toFixed(1) }}%
              </span>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.avgScore')" :width="100" align="right">
            <template #default="{ row }">
              <span class="tabular-nums">{{ row.avgScore.toFixed(1) }}</span>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.star3Rate')" :width="100" align="right">
            <template #default="{ row }">
              <span class="tabular-nums">{{ row.star3RatePct.toFixed(1) }}%</span>
            </template>
          </vxe-column>
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
