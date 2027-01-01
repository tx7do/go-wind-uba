<script lang="ts" setup>
import type { ubaservicev1_LifecycleResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchLifecycle, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const newUserDays = ref(7);
const churnDays = ref(30);

const data = ref<ubaservicev1_LifecycleResponse>();

const STAGE_COLORS: Record<string, string> = {
  active: '#10b981',
  churned: '#f43f5e',
  new_user: '#3b82f6',
  reactivated: '#8b5cf6',
  retained: '#f59e0b',
};

const rows = computed(() => {
  return (data.value?.stages ?? []).map((s) => {
    const key = s.stage ?? '';
    return {
      color: STAGE_COLORS[key] ?? '#64748b',
      pct: Number(s.percentage ?? 0) * 100,
      stage: key,
      stageLabel: s.stageLabel || key,
      userCount: Number(s.userCount ?? 0),
    };
  });
});

const chartRows = computed(() => rows.value.filter((r) => r.userCount > 0));
const hasData = computed(() => rows.value.length > 0);
const totalUsers = computed(() => Number(data.value?.totalUsers ?? 0));
const activeStageCount = computed(() => chartRows.value.length);
const topStage = computed(() => {
  if (chartRows.value.length === 0) return null;
  return [...chartRows.value].sort((a, b) => b.userCount - a.userCount)[0];
});

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const chartOption = computed(() => {
  const dark = isDark.value;
  const cardBg = dark ? '#111827' : '#ffffff';
  const axisColor = dark ? '#94a3b8' : '#64748b';
  return {
    animationDuration: 450,
    animationEasing: 'cubicOut',
    legend: {
      bottom: 0,
      icon: 'circle',
      itemGap: 16,
      itemHeight: 8,
      itemWidth: 8,
      left: 'center',
      textStyle: { color: axisColor, fontSize: 12 },
    },
    series: [
      {
        center: ['50%', '44%'],
        data: (chartRows.value.length > 0 ? chartRows.value : rows.value).map(
          (r) => ({
            itemStyle: { color: r.color },
            name: r.stageLabel,
            value: r.userCount,
          }),
        ),
        emphasis: { scale: true, scaleSize: 5 },
        itemStyle: {
          borderColor: cardBg,
          borderRadius: 6,
          borderWidth: 3,
        },
        label: { show: false },
        labelLine: { show: false },
        radius: ['54%', '78%'],
        type: 'pie',
      },
    ],
    tooltip: {
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      extraCssText: dark
        ? 'box-shadow: 0 12px 28px rgba(0,0,0,0.45); border-radius: 8px; padding: 10px 12px;'
        : 'box-shadow: 0 12px 28px rgba(15,23,42,0.10); border-radius: 8px; padding: 10px 12px;',
      formatter: '{b}: <b>{c}</b> ({d}%)',
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
      trigger: 'item',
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
    data.value = await fetchLifecycle({
      churnDays: churnDays.value,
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
    'lifecycle-stages',
    ['stage', 'stageLabel', 'userCount', 'percentage'],
    rows.value.map((r) => [
      r.stage,
      r.stageLabel,
      r.userCount,
      r.pct.toFixed(2),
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
          <IconifyIcon class="size-5" icon="lucide:git-fork" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.lifecycle') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs tabular-nums">
            {{ $t('page.analytics.newUserDays') }} {{ newUserDays }}
            {{ $t('page.analytics.days') }} ·
            {{ $t('page.analytics.churnDays') }} {{ churnDays }}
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
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center gap-4 rounded-xl border px-4 py-3 shadow-sm"
    >
      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.analytics.newUserDays') }}
        </span>
        <a-input-number v-model:value="newUserDays" :min="1" class="w-24" size="small" />
        <span class="text-muted-foreground text-xs">{{ $t('page.analytics.days') }}</span>
      </div>
      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.analytics.churnDays') }}
        </span>
        <a-input-number v-model:value="churnDays" :min="1" class="w-24" size="small" />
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
            {{ $t('page.analytics.totalUsers') }}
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
          {{ totalUsers.toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.stage') }}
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
          {{ activeStageCount }} / {{ rows.length }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            TOP 1 ({{ $t('page.analytics.stage') }})
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:crown" />
          </span>
        </div>
        <div class="mt-2 flex items-baseline justify-between gap-2">
          <span class="text-foreground truncate text-2xl font-semibold tracking-tight">
            {{ topStage?.stageLabel ?? '—' }}
          </span>
          <span
            v-if="topStage"
            class="text-primary shrink-0 text-xs font-semibold tabular-nums"
          >
            {{ topStage.pct.toFixed(1) }}%
          </span>
        </div>
      </div>
    </div>

    <!-- 左右双栏：环形图 + 阶段明细表 -->
    <div class="grid grid-cols-1 gap-4 lg:grid-cols-12">
      <div
        class="border-border/70 bg-card relative overflow-hidden rounded-xl border shadow-sm lg:col-span-6"
      >
        <a-spin
          v-if="loading"
          class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
        />
        <div class="border-border/60 border-b px-4 py-3">
          <span class="text-foreground text-sm font-semibold">
            {{ $t('page.analytics.lifecycle') }}
          </span>
        </div>
        <div class="p-4">
          <div
            v-show="!loading && !hasData"
            class="flex h-[320px] items-center justify-center"
          >
            <a-empty :description="$t('page.analytics.noData')" />
          </div>
          <div v-show="loading || hasData" class="relative h-[340px] w-full">
            <EchartsUI ref="chartRef" height="100%" width="100%" />
            <div
              v-show="hasData && !loading"
              class="pointer-events-none absolute inset-x-0 top-[44%] flex -translate-y-1/2 flex-col items-center justify-center"
            >
              <span class="text-muted-foreground text-xs font-medium">
                {{ $t('page.analytics.totalUsers') }}
              </span>
              <span
                class="text-foreground mt-1 text-3xl font-semibold tracking-tight tabular-nums"
              >
                {{ totalUsers.toLocaleString() }}
              </span>
            </div>
          </div>
        </div>
      </div>

      <div
        class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm lg:col-span-6"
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
            :row-config="{ keyField: 'stage' }"
            border="inner"
            round
            show-overflow
            size="small"
          >
            <vxe-column :min-width="130" :title="$t('page.analytics.stage')" field="stageLabel">
              <template #default="{ row }">
                <div class="flex items-center gap-2">
                  <span
                    :style="{ backgroundColor: row.color }"
                    class="inline-block size-2.5 shrink-0 rounded-full"
                  />
                  <span class="font-medium">{{ row.stageLabel }}</span>
                </div>
              </template>
            </vxe-column>
            <vxe-column
              :title="$t('page.analytics.userCount')"
              :width="100"
              align="right"
              field="userCount"
            >
              <template #default="{ row }">
                <span class="font-semibold tabular-nums">
                  {{ row.userCount.toLocaleString() }}
                </span>
              </template>
            </vxe-column>
            <vxe-column
              :title="$t('page.analytics.percentage')"
              :width="150"
              align="right"
            >
              <template #default="{ row }">
                <div class="flex items-center justify-end gap-2">
                  <div class="bg-muted/40 h-1.5 w-16 overflow-hidden rounded-full">
                    <div
                      :style="{
                        width: `${Math.min(row.pct, 100)}%`,
                        backgroundColor: row.color,
                      }"
                      class="h-full rounded-full"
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
    </div>
  </Page>
</template>
