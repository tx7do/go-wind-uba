<script lang="ts" setup>
import type { ubaservicev1_WhaleTierResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchWhaleTier } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

const { isDark } = usePreferences();

const loading = ref(false);
const data = ref<ubaservicev1_WhaleTierResponse>();

const TIER_COLORS: Record<string, string> = {
  dolphin: '#f59e0b',
  minnow: '#3b82f6',
  none: '#64748b',
  whale: '#f43f5e',
};

const TIER_TAG_COLORS: Record<string, string> = {
  dolphin: 'orange',
  minnow: 'blue',
  none: 'default',
  whale: 'red',
};

const rows = computed(() =>
  (data.value?.segments ?? []).map((s) => {
    const key = s.tier || 'none';
    return {
      arppu: Number(s.arppu ?? 0),
      color: TIER_COLORS[key] ?? '#64748b',
      pct: Number(s.percentage ?? 0) * 100,
      revenueSharePct: Number(s.revenueShare ?? 0) * 100,
      tagColor: TIER_TAG_COLORS[key] ?? 'default',
      tier: key,
      tierLabel: s.tierLabel || key,
      totalAmount: Number(s.totalAmount ?? 0),
      userCount: Number(s.userCount ?? 0),
    };
  }),
);

const hasData = computed(() => rows.value.length > 0);
const totalUsers = computed(() => Number(data.value?.totalUsers ?? 0));
const totalRevenue = computed(() => Number(data.value?.totalRevenue ?? 0));
const payingUsers = computed(() =>
  rows.value.filter((r) => r.totalAmount > 0).reduce((a, b) => a + b.userCount, 0),
);

const userChartRef = ref<EchartsUIType>();
const revChartRef = ref<EchartsUIType>();
const { renderEcharts: renderUserChart } = useEcharts(userChartRef);
const { renderEcharts: renderRevChart } = useEcharts(revChartRef);

function buildDonutOption(
  items: { color: string; name: string; value: number }[],
) {
  const dark = isDark.value;
  const cardBg = dark ? '#111827' : '#ffffff';
  const axisColor = dark ? '#94a3b8' : '#64748b';
  return {
    animationDuration: 450,
    legend: {
      bottom: 0,
      icon: 'circle',
      itemGap: 14,
      itemHeight: 8,
      itemWidth: 8,
      left: 'center',
      textStyle: { color: axisColor, fontSize: 12 },
    },
    series: [
      {
        center: ['50%', '43%'],
        data: items
          .filter((i) => i.value > 0)
          .map((i) => ({
            itemStyle: { color: i.color },
            name: i.name,
            value: i.value,
          })),
        emphasis: { scale: true, scaleSize: 5 },
        itemStyle: { borderColor: cardBg, borderRadius: 6, borderWidth: 3 },
        label: { show: false },
        labelLine: { show: false },
        radius: ['52%', '76%'],
        type: 'pie',
      },
    ],
    tooltip: {
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      formatter: '{b}: <b>{c}</b> ({d}%)',
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
      trigger: 'item',
    },
  } as any;
}

async function syncCharts() {
  if (!hasData.value) return;
  await nextTick();
  renderUserChart(
    buildDonutOption(
      rows.value.map((r) => ({
        color: r.color,
        name: r.tierLabel,
        value: r.userCount,
      })),
    ),
    true,
  );
  renderRevChart(
    buildDonutOption(
      rows.value.map((r) => ({
        color: r.color,
        name: r.tierLabel,
        value: Number(r.totalAmount.toFixed(2)),
      })),
    ),
    true,
  );
}

async function load() {
  loading.value = true;
  try {
    data.value = await fetchWhaleTier({});
  } catch {
    data.value = undefined;
  } finally {
    loading.value = false;
    void syncCharts();
  }
}

function handleExport() {
  if (!hasData.value) return;
  exportCsv(
    'whale-tier',
    ['tier', 'userCount', 'userPct', 'totalAmount', 'revenueSharePct', 'arppu'],
    rows.value.map((r) => [
      r.tierLabel,
      r.userCount,
      r.pct.toFixed(2),
      r.totalAmount.toFixed(2),
      r.revenueSharePct.toFixed(2),
      r.arppu.toFixed(2),
    ]),
  );
}

watch([rows, isDark], () => void syncCharts());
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
          <IconifyIcon class="size-5" icon="lucide:gem" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.whaleTier') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ $t('page.analytics.percentage') }} ·
            {{ $t('page.analytics.revenueShare') }} ·
            {{ $t('page.analytics.arppu') }}
          </p>
        </div>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <a-button :loading="loading" @click="load">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:refresh-cw" />
          </template>
          {{ $t('page.analytics.refresh') }}
        </a-button>
        <a-button :disabled="!hasData" @click="handleExport">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:download" />
          </template>
          {{ $t('page.analytics.exportCsv') }}
        </a-button>
      </div>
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
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ totalUsers.toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.totalPayUsers') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-amber-500/10 text-amber-500 dark:bg-amber-500/15 dark:text-amber-400"
          >
            <IconifyIcon class="size-4" icon="lucide:crown" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ payingUsers.toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.totalRevenue') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-rose-500/10 text-rose-500 dark:bg-rose-500/15 dark:text-rose-400"
          >
            <IconifyIcon class="size-4" icon="lucide:dollar-sign" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ totalRevenue.toLocaleString(undefined, { minimumFractionDigits: 2, maximumFractionDigits: 2 }) }}
        </div>
      </div>
    </div>

    <!-- 双环形图对比（用户占比 vs 收入贡献） -->
    <div v-if="hasData" class="mb-4 grid grid-cols-1 gap-4 lg:grid-cols-2">
      <div class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm">
        <div class="border-border/60 border-b px-4 py-3">
          <span class="text-foreground text-sm font-semibold">
            {{ $t('page.analytics.userCount') }} · {{ $t('page.analytics.percentage') }}
          </span>
        </div>
        <div class="relative h-[260px] p-4">
          <EchartsUI ref="userChartRef" height="100%" width="100%" />
          <div
            class="pointer-events-none absolute inset-x-0 top-[43%] flex -translate-y-1/2 flex-col items-center justify-center"
          >
            <span class="text-muted-foreground text-[11px]">{{ $t('page.analytics.totalUsers') }}</span>
            <span class="text-foreground text-xl font-semibold tabular-nums">{{ totalUsers }}</span>
          </div>
        </div>
      </div>

      <div class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm">
        <div class="border-border/60 border-b px-4 py-3">
          <span class="text-foreground text-sm font-semibold">
            {{ $t('page.analytics.revenueShare') }}
          </span>
        </div>
        <div class="relative h-[260px] p-4">
          <EchartsUI ref="revChartRef" height="100%" width="100%" />
          <div
            class="pointer-events-none absolute inset-x-0 top-[43%] flex -translate-y-1/2 flex-col items-center justify-center"
          >
            <span class="text-muted-foreground text-[11px]">{{ $t('page.analytics.totalRevenue') }}</span>
            <span class="text-foreground text-lg font-semibold tabular-nums">
              {{ totalRevenue.toLocaleString(undefined, { maximumFractionDigits: 0 }) }}
            </span>
          </div>
        </div>
      </div>
    </div>

    <!-- 明细表 -->
    <div class="border-border/70 bg-card relative overflow-hidden rounded-xl border shadow-sm">
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.funnelDetailTitle') }}
        </span>
      </div>
      <div class="p-3">
        <div v-if="!loading && !hasData" class="flex h-[220px] items-center justify-center">
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <vxe-table
          v-else
          :column-config="{ resizable: true }"
          :data="rows"
          :row-config="{ keyField: 'tier' }"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column :title="$t('page.analytics.tier')" :width="120">
            <template #default="{ row }">
              <a-tag :color="row.tagColor">{{ row.tierLabel }}</a-tag>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.userCount')" :width="100" align="right" field="userCount" />
          <vxe-column :title="$t('page.analytics.percentage')" :width="140" align="right">
            <template #default="{ row }">
              <div class="flex items-center justify-end gap-2">
                <div class="bg-muted/40 h-1.5 w-14 overflow-hidden rounded-full">
                  <div :style="{ width: `${Math.min(row.pct, 100)}%`, backgroundColor: row.color }" class="h-full rounded-full" />
                </div>
                <span class="text-muted-foreground w-12 text-right text-xs tabular-nums">{{ row.pct.toFixed(1) }}%</span>
              </div>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.totalAmount')" :width="130" align="right">
            <template #default="{ row }">
              <span class="font-medium tabular-nums">{{ row.totalAmount.toFixed(2) }}</span>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.revenueShare')" :width="150" align="right">
            <template #default="{ row }">
              <div class="flex items-center justify-end gap-2">
                <div class="bg-muted/40 h-1.5 w-14 overflow-hidden rounded-full">
                  <div :style="{ width: `${Math.min(row.revenueSharePct, 100)}%`, backgroundColor: row.color }" class="h-full rounded-full" />
                </div>
                <span
                  :class="row.revenueSharePct > 50 ? 'font-semibold text-rose-500' : 'text-muted-foreground'"
                  class="w-12 text-right text-xs tabular-nums"
                >
                  {{ row.revenueSharePct.toFixed(1) }}%
                </span>
              </div>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.arppu')" :width="120" align="right">
            <template #default="{ row }">
              <span class="tabular-nums">{{ row.arppu.toFixed(2) }}</span>
            </template>
          </vxe-column>
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
