<script lang="ts" setup>
import type { ubaservicev1_RetentionResponse } from '#/generated/api/admin/service/v1';

import { computed, ref } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import { usePreferences } from '@vben/preferences';

import dayjs from 'dayjs';

import { fetchRetention, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(30));
const loading = ref(false);
const data = ref<ubaservicev1_RetentionResponse>();

// 留存配置：最大偏移天数、留存类型
const maxOffsetDays = ref(7);
const offsetOptions = [3, 7, 14, 30];
const retentionType = ref<'ACTIVE' | 'EVENT'>('ACTIVE');
const retentionEventName = ref('');

const offsets = computed(() =>
  (data.value?.offsetDays ?? []).map((o) => Number(o)),
);

const cohorts = computed(() => {
  return (data.value?.cohorts ?? []).map((c) => {
    const ts = Number(c.cohortDate ?? 0);
    const size = Number(c.size ?? 0);
    const cellMap = new Map<number, { count: number; rate: number }>();
    for (const cell of c.cells ?? []) {
      const off = Number(cell.offsetDays ?? 0);
      const count = Number(cell.count ?? 0);
      const rawRate = Number(cell.rate ?? 0);
      cellMap.set(off, {
        count,
        rate: Math.max(0, Math.min(rawRate, 1)),
      });
    }
    return {
      cellMap,
      dateLabel: ts > 0 ? dayjs(ts).format('YYYY-MM-DD') : '—',
      rawDate: ts,
      size,
    };
  });
});

const hasData = computed(() => cohorts.value.length > 0);
const totalCohortUsers = computed(() =>
  cohorts.value.reduce((acc, c) => acc + c.size, 0),
);

function avgRateForOffset(off: number): number | null {
  if (!offsets.value.includes(off) || cohorts.value.length === 0) return null;
  let sum = 0;
  let cnt = 0;
  for (const c of cohorts.value) {
    const cell = c.cellMap.get(off);
    if (cell && c.size > 0) {
      sum += cell.rate;
      cnt++;
    }
  }
  return cnt > 0 ? (sum / cnt) * 100 : null;
}

const avgD1 = computed(() => avgRateForOffset(1));
const avgD7 = computed(() => avgRateForOffset(7));

function cellStyle(rate: number): Record<string, string> {
  const dark = isDark.value;
  if (rate <= 0) {
    return {
      backgroundColor: dark ? 'rgba(148, 163, 184, 0.05)' : '#f4f7fb',
      color: dark ? '#64748b' : '#94a3b8',
    };
  }
  // 平滑冷海蓝透明度渐变，确保暗色与亮色都柔和易读
  const alpha = dark ? 0.16 + rate * 0.72 : 0.1 + rate * 0.78;
  return {
    backgroundColor: `rgba(59, 130, 246, ${alpha.toFixed(3)})`,
    color: dark ? '#f8fafc' : rate >= 0.45 ? '#ffffff' : '#1e3a8a',
  };
}

function getCell(
  cellMap: Map<number, { count: number; rate: number }>,
  off: number,
) {
  return cellMap.get(off) ?? { count: 0, rate: 0 };
}

async function load() {
  loading.value = true;
  try {
    data.value = await fetchRetention({
      eventName:
        retentionType.value === 'EVENT' ? retentionEventName.value : undefined,
      maxOffsetDays: maxOffsetDays.value,
      retentionType: retentionType.value,
      timeRange: range.value,
    });
  } catch {
    data.value = undefined;
  } finally {
    loading.value = false;
  }
}

function handleExport() {
  const resp = data.value;
  if (!resp) return;
  const rows: (null | number | string | undefined)[][] = [];
  for (const cohort of resp.cohorts || []) {
    const ts = Number(cohort.cohortDate ?? 0);
    const date = ts > 0 ? dayjs(ts).format('YYYY-MM-DD') : '';
    for (const cell of cohort.cells || []) {
      rows.push([date, cohort.size, cell.offsetDays, cell.count, cell.rate]);
    }
  }
  exportCsv(
    'retention',
    ['cohortDate', 'size', 'offsetDays', 'count', 'rate'],
    rows,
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
          <IconifyIcon class="size-5" icon="lucide:repeat" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.retention') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{
              retentionType === 'ACTIVE'
                ? $t('page.analytics.retentionActive')
                : $t('page.analytics.retentionByEvent')
            }}
            · {{ maxOffsetDays }} {{ $t('page.analytics.retentionUnit') }}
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

    <!-- 配置栏卡片 -->
    <div
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center gap-4 rounded-xl border px-4 py-3 shadow-sm"
    >
      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.analytics.offsetDays') }}
        </span>
        <div
          class="border-border/70 bg-muted/40 inline-flex items-center rounded-lg border p-0.5"
        >
          <button
            v-for="d in offsetOptions"
            :key="d"
            :class="
              maxOffsetDays === d
                ? 'bg-primary text-primary-foreground shadow-sm'
                : 'text-muted-foreground hover:text-foreground'
            "
            class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium transition-all"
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

      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.analytics.retentionTypeLabel') }}
        </span>
        <a-select v-model:value="retentionType" class="w-32" size="small" @change="load">
          <a-select-option value="ACTIVE">
            {{ $t('page.analytics.retentionActive') }}
          </a-select-option>
          <a-select-option value="EVENT">
            {{ $t('page.analytics.retentionByEvent') }}
          </a-select-option>
        </a-select>
      </div>

      <div v-if="retentionType === 'EVENT'" class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.analytics.eventName') }}
        </span>
        <a-input
          v-model:value="retentionEventName"
          :placeholder="$t('ui.placeholder.input')"
          allow-clear
          class="w-44"
          size="small"
          @press-enter="load"
        />
      </div>
    </div>

    <!-- KPI 摘要卡片 -->
    <div class="mb-4 grid grid-cols-2 gap-3.5 lg:grid-cols-4">
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.cohortSize') }}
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
          {{ totalCohortUsers.toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.statDate') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-violet-500/10 text-violet-500 dark:bg-violet-500/15 dark:text-violet-400"
          >
            <IconifyIcon class="size-4" icon="lucide:calendar-range" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ cohorts.length }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">D1</span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:trending-up" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ avgD1 !== null ? `${avgD1.toFixed(1)}%` : '—' }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">D7</span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:award" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ avgD7 !== null ? `${avgD7.toFixed(1)}%` : '—' }}
        </div>
      </div>
    </div>

    <!-- 留存矩阵热力表 -->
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
          {{ $t('page.analytics.retention') }}
        </span>
        <!-- 紧凑色阶图例 -->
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
          class="flex h-[260px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>

        <table v-else class="w-full border-separate border-spacing-1.5 text-xs">
          <thead>
            <tr>
              <th
                class="text-muted-foreground w-28 px-2 py-2 text-left font-medium"
              >
                {{ $t('page.analytics.statDate') }}
              </th>
              <th
                class="text-muted-foreground w-20 px-2 py-2 text-right font-medium"
              >
                {{ $t('page.analytics.cohortSize') }}
              </th>
              <th
                v-for="off in offsets"
                :key="off"
                class="text-muted-foreground min-w-[74px] px-2 py-2 text-center font-medium tabular-nums"
              >
                +{{ off }}d
              </th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="c in cohorts" :key="c.rawDate">
              <td
                class="text-foreground px-2 py-2 font-medium whitespace-nowrap tabular-nums"
              >
                {{ c.dateLabel }}
              </td>
              <td
                class="text-muted-foreground px-2 py-2 text-right font-medium tabular-nums"
              >
                {{ c.size.toLocaleString() }}
              </td>
              <td
                v-for="off in offsets"
                :key="off"
                class="p-0"
              >
                <a-tooltip
                  :title="`${c.dateLabel}  +${off}d  ·  ${getCell(c.cellMap, off).count} / ${c.size} (${(getCell(c.cellMap, off).rate * 100).toFixed(1)}%)`"
                >
                  <div
                    :style="cellStyle(getCell(c.cellMap, off).rate)"
                    class="flex h-12 flex-col items-center justify-center rounded-md px-1.5 transition-transform hover:scale-[1.03]"
                  >
                    <span class="text-xs leading-tight font-semibold tabular-nums">
                      {{ (getCell(c.cellMap, off).rate * 100).toFixed(1) }}%
                    </span>
                    <span class="mt-0.5 text-[10px] leading-none opacity-75 tabular-nums">
                      {{ getCell(c.cellMap, off).count }}
                    </span>
                  </div>
                </a-tooltip>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </Page>
</template>
