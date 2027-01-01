<script lang="ts" setup>
import type { ubaservicev1_AnomalyResponse } from '#/generated/api/admin/service/v1';

import { computed, ref } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import { $t } from '@vben/locales';

import dayjs from 'dayjs';

import { fetchAnomaly, lastDaysRange } from '#/api';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';
import { useEventOptions } from '../components/use-event-options';

const { eventOptions } = useEventOptions();

// 取近 14 天，覆盖 7 日基线
const range = ref(lastDaysRange(14));
const loading = ref(false);
const eventName = ref<string | undefined>(undefined);

const data = ref<ubaservicev1_AnomalyResponse>();

const rows = computed(() =>
  (data.value?.points ?? []).map((p, idx) => ({
    baseline: Number(p.baseline ?? 0),
    dateLabel: p.statDate ? dayjs(Number(p.statDate)).format('YYYY-MM-DD') : '-',
    eventName: p.eventName || '-',
    isAnomaly: Boolean(p.isAnomaly),
    pv: Number(p.pv ?? 0),
    rank: idx + 1,
    wowChange: Number(p.wowChange ?? 0) * 100,
  })),
);
const hasData = computed(() => rows.value.length > 0);
const anomalyCount = computed(() => Number(data.value?.anomalyCount ?? 0));
const anomalyRate = computed(() =>
  rows.value.length > 0 ? (anomalyCount.value / rows.value.length) * 100 : 0,
);

async function load() {
  loading.value = true;
  try {
    data.value = await fetchAnomaly({
      eventName: eventName.value || undefined,
      timeRange: range.value,
    });
  } catch {
    data.value = undefined;
  } finally {
    loading.value = false;
  }
}

function handleExport() {
  if (!hasData.value) return;
  exportCsv(
    'anomaly-detection',
    ['eventName', 'statDate', 'pv', 'baseline', 'wowChangePct', 'isAnomaly'],
    rows.value.map((r) => [
      r.eventName,
      r.dateLabel,
      r.pv,
      r.baseline.toFixed(0),
      r.wowChange.toFixed(2),
      r.isAnomaly ? 1 : 0,
    ]),
  );
}

function onToolbarChange(payload: { endMs: number; startMs: number }) {
  range.value = { endMs: payload.endMs, startMs: payload.startMs };
  void load();
}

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
          <IconifyIcon class="size-5" icon="lucide:activity" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.anomaly') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ eventName || $t('page.analytics.allEvents') }}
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
          :placeholder="$t('page.analytics.eventNameOptional')"
          allow-clear
          class="w-56"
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

    <!-- 3 KPI 卡片 -->
    <div class="mb-4 grid grid-cols-1 gap-3.5 sm:grid-cols-3">
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.anomalyCount') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-rose-500/10 text-rose-500 dark:bg-rose-500/15 dark:text-rose-400"
          >
            <IconifyIcon class="size-4" icon="lucide:triangle-alert" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ anomalyCount.toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.totalEvents') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:activity" />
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
            {{ $t('page.analytics.percentage') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-amber-500/10 text-amber-500 dark:bg-amber-500/15 dark:text-amber-400"
          >
            <IconifyIcon class="size-4" icon="lucide:percent" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ anomalyRate.toFixed(1) }}%
        </div>
      </div>
    </div>

    <!-- 明细表 -->
    <div
      class="border-border/70 bg-card relative overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.anomaly') }}
        </span>
      </div>
      <div class="p-3">
        <div
          v-if="!loading && !hasData"
          class="flex h-[240px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <vxe-table
          v-else
          :column-config="{ resizable: true }"
          :data="rows"
          :max-height="460"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column :min-width="150" :title="$t('page.analytics.eventName')" field="eventName" />
          <vxe-column :title="$t('page.analytics.statDate')" :width="120" field="dateLabel" />
          <vxe-column :title="$t('page.analytics.pv')" :width="100" align="right" field="pv" />
          <vxe-column :title="$t('page.analytics.baseline')" :width="110" align="right">
            <template #default="{ row }">
              <span class="tabular-nums">{{ row.baseline.toFixed(0) }}</span>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.wowChange')" :width="120" align="right">
            <template #default="{ row }">
              <span
                :class="
                  row.wowChange >= 0
                    ? 'bg-emerald-500/10 text-emerald-400'
                    : 'bg-rose-500/10 text-rose-400'
                "
                class="rounded px-1.5 py-0.5 text-xs font-medium tabular-nums"
              >
                {{ row.wowChange >= 0 ? '+' : '' }}{{ row.wowChange.toFixed(2) }}%
              </span>
            </template>
          </vxe-column>
          <vxe-column :title="$t('page.analytics.isAnomaly')" :width="100" align="center">
            <template #default="{ row }">
              <a-tag v-if="row.isAnomaly" color="red">
                {{ $t('page.analytics.anomaly') }}
              </a-tag>
              <span v-else class="text-muted-foreground">-</span>
            </template>
          </vxe-column>
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
