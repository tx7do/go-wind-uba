<script lang="ts" setup>
import type { ubaservicev1_ServerRetentionResponse } from '#/generated/api/admin/service/v1';

import { computed, ref } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import { usePreferences } from '@vben/preferences';

import { fetchServerRetention, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(14));
const loading = ref(false);
const serverId = ref('');
const maxOffsetDays = ref(7);
const offsetPresets = [3, 7, 14, 30];

const data = ref<ubaservicev1_ServerRetentionResponse>();

const offsets = computed(() =>
  (data.value?.offsetDays ?? []).map((o) => Number(o)),
);
const rows = computed(() =>
  (data.value?.rows ?? []).map((r) => {
    const rates: Record<number, number> = {};
    for (const d of offsets.value) {
      rates[d] = Math.max(
        0,
        Math.min(Number(r.retentionRates?.[String(d)] ?? 0), 1),
      );
    }
    return {
      cohortSize: Number(r.cohortSize ?? 0),
      rates,
      serverId: r.serverId || '-',
    };
  }),
);
const hasData = computed(() => rows.value.length > 0);
const totalCohort = computed(() =>
  rows.value.reduce((acc, r) => acc + r.cohortSize, 0),
);

function avgForOffset(day: number): number | null {
  if (!offsets.value.includes(day) || rows.value.length === 0) return null;
  const sum = rows.value.reduce((acc, r) => acc + (r.rates[day] ?? 0), 0);
  return (sum / rows.value.length) * 100;
}
const avgD1 = computed(() => avgForOffset(1));

function cellStyle(rate: number): Record<string, string> {
  const dark = isDark.value;
  if (rate <= 0) {
    return {
      backgroundColor: dark ? 'rgba(148, 163, 184, 0.05)' : '#f4f7fb',
      color: dark ? '#64748b' : '#94a3b8',
    };
  }
  const alpha = dark ? 0.16 + rate * 0.72 : 0.1 + rate * 0.78;
  return {
    backgroundColor: `rgba(59, 130, 246, ${alpha.toFixed(3)})`,
    color: dark ? '#f8fafc' : rate >= 0.45 ? '#ffffff' : '#1e3a8a',
  };
}

async function load() {
  loading.value = true;
  try {
    data.value = await fetchServerRetention({
      maxOffsetDays: maxOffsetDays.value,
      serverId: serverId.value.trim() || undefined,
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
    'server-retention',
    ['serverId', 'cohortSize', ...offsets.value.map((d) => `D${d}`)],
    rows.value.map((r) => [
      r.serverId,
      r.cohortSize,
      ...offsets.value.map((d) => ((r.rates[d] ?? 0) * 100).toFixed(1)),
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
          <IconifyIcon class="size-5" icon="lucide:server" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.serverRetention') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs tabular-nums">
            {{ serverId || $t('page.analytics.allEvents') }} · {{ maxOffsetDays }}
            {{ $t('page.analytics.retentionUnit') }}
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
          {{ $t('page.analytics.serverId') }}
        </span>
        <a-input
          v-model:value="serverId"
          :placeholder="$t('page.analytics.serverIdOptional')"
          allow-clear
          class="w-40"
          size="small"
          @press-enter="load"
        />
      </div>
      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.analytics.maxOffsetDays') }}
        </span>
        <div
          class="border-border/70 bg-muted/40 inline-flex items-center rounded-lg border p-0.5"
        >
          <button
            v-for="d in offsetPresets"
            :key="d"
            :class="
              maxOffsetDays === d
                ? 'bg-primary text-primary-foreground shadow-sm'
                : 'text-muted-foreground hover:text-foreground'
            "
            class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium tabular-nums transition-all"
            type="button"
            @click="
              maxOffsetDays = d;
              load();
            "
          >
            {{ d }} {{ $t('page.analytics.retentionUnit') }}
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
            {{ $t('page.analytics.serverId') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:server" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ rows.length }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.cohortSize') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:users" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ totalCohort.toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">D1</span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:trending-up" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ avgD1 !== null ? `${avgD1.toFixed(1)}%` : '—' }}
        </div>
      </div>
    </div>

    <!-- 滚服留存热力矩阵 -->
    <div
      class="border-border/70 bg-card relative overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div
        class="border-border/60 flex flex-wrap items-center justify-between gap-2 border-b px-4 py-3"
      >
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.serverRetention') }}
        </span>
        <div class="text-muted-foreground flex items-center gap-2 text-[11px]">
          <span>0%</span>
          <div class="flex items-center gap-1">
            <span
              v-for="step in [0, 0.25, 0.5, 0.75, 1]"
              :key="step"
              :style="{ backgroundColor: cellStyle(step).backgroundColor }"
              class="border-border/40 inline-block h-3 w-5 rounded-sm border"
            />
          </div>
          <span>100%</span>
        </div>
      </div>

      <div class="overflow-x-auto p-4">
        <div
          v-if="!loading && !hasData"
          class="flex h-[240px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>
        <table v-else class="w-full border-separate border-spacing-1.5 text-xs">
          <thead>
            <tr>
              <th class="text-muted-foreground min-w-[72px] whitespace-nowrap px-2 py-2 text-left font-medium">
                {{ $t('page.analytics.serverId') }}
              </th>
              <th class="text-muted-foreground min-w-[88px] whitespace-nowrap px-2 py-2 text-right font-medium">
                {{ $t('page.analytics.cohortSize') }}
              </th>
              <th
                v-for="d in offsets"
                :key="d"
                class="text-muted-foreground min-w-[70px] px-2 py-2 text-center font-medium tabular-nums"
              >
                D{{ d }}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="r in rows" :key="r.serverId">
              <td class="text-foreground px-2 py-2 font-medium">{{ r.serverId }}</td>
              <td class="text-muted-foreground px-2 py-2 text-right font-medium tabular-nums">
                {{ r.cohortSize.toLocaleString() }}
              </td>
              <td v-for="d in offsets" :key="d" class="p-0">
                <div
                  :style="cellStyle(r.rates[d] ?? 0)"
                  class="flex h-10 items-center justify-center rounded-md text-xs font-semibold tabular-nums"
                >
                  {{ ((r.rates[d] ?? 0) * 100).toFixed(1) }}%
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </Page>
</template>
