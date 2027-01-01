<script lang="ts" setup>
import type { ubaservicev1_ClickResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, onMounted, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchClick, fetchGroupBy, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const pageUrl = ref('');
const urlOptions = ref<{ label: string; value: string }[]>([]);
const gridSize = ref(20);
const gridPresets = [10, 20, 40];

async function loadUrlOptions() {
  try {
    const resp = await fetchGroupBy({
      dimension: 'page_url',
      metric: 'COUNT',
      timeRange: lastDaysRange(90),
      topN: 50,
    });
    const opts: { label: string; value: string }[] = [];
    for (const b of resp?.buckets ?? []) {
      const url = (b.label || '').trim();
      if (!url || url === 'unknown' || url === 'null') continue;
      opts.push({ label: `${url} · ${Number(b.value ?? 0)}`, value: url });
    }
    urlOptions.value = opts;
  } catch {
    // 静默降级，仍支持手动输入任意 URL
  }
}

onMounted(() => {
  void loadUrlOptions();
});

const data = ref<ubaservicev1_ClickResponse>();

const hasPoints = computed(() => (data.value?.points?.length ?? 0) > 0);
const topElements = computed(() =>
  (data.value?.topElements ?? []).map((el, idx) => ({
    count: Number(el.count ?? 0),
    elementXpath: el.elementXpath || '-',
    pct: Number(el.percentage ?? 0) * 100,
    rank: idx + 1,
  })),
);

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const chartOption = computed(() => {
  const dark = isDark.value;
  const points = data.value?.points ?? [];
  const xCoords = [...new Set(points.map((p) => Number(p.x ?? 0)))].sort(
    (a, b) => a - b,
  );
  const yCoords = [...new Set(points.map((p) => Number(p.y ?? 0)))].sort(
    (a, b) => a - b,
  );
  const xIdxMap = new Map(xCoords.map((x, i) => [x, i]));
  const yIdxMap = new Map(yCoords.map((y, i) => [y, i]));
  const heatData = points.map((p) => [
    xIdxMap.get(Number(p.x ?? 0)) ?? 0,
    yIdxMap.get(Number(p.y ?? 0)) ?? 0,
    Number(p.count ?? 0),
  ]);
  const maxCount = points.reduce(
    (m, p) => Math.max(m, Number(p.count ?? 0)),
    0,
  );
  const axisColor = dark ? '#94a3b8' : '#64748b';
  const splitColor = dark
    ? 'rgba(148, 163, 184, 0.10)'
    : 'rgba(15, 23, 42, 0.06)';
  const axisLineColor = dark ? '#263349' : '#e2e8f0';

  return {
    grid: {
      bottom: 36,
      containLabel: true,
      left: 20,
      right: 52,
      top: 68,
    },
    series: [
      {
        data: heatData,
        emphasis: {
          itemStyle: { shadowBlur: 14, shadowColor: 'rgba(59,130,246,0.55)' },
        },
        itemStyle: {
          borderColor: dark ? '#111827' : '#ffffff',
          borderRadius: 6,
          borderWidth: 2,
        },
        label: {
          color: '#f8fafc',
          fontSize: 12,
          fontWeight: 600,
          show: heatData.length <= 40,
        },
        type: 'heatmap',
      },
    ],
    tooltip: {
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      extraCssText: dark
        ? 'box-shadow: 0 12px 28px rgba(0,0,0,0.45); border-radius: 8px; padding: 10px 12px;'
        : 'box-shadow: 0 12px 28px rgba(15,23,42,0.10); border-radius: 8px; padding: 10px 12px;',
      formatter: (params: any) => {
        const x = xCoords[params.value[0]] ?? 0;
        const y = yCoords[params.value[1]] ?? 0;
        return `<div style="font-size:12px;line-height:1.6;">
          <div><b>(${x}, ${y}) px</b></div>
          <div>${$t('page.analytics.clickCount')}: <b style="font-variant-numeric:tabular-nums;">${params.value[2]}</b></div>
        </div>`;
      },
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
    },
    visualMap: {
      calculable: true,
      inRange: { color: ['#1d4ed8', '#06b6d4', '#f59e0b', '#ef4444'] },
      left: 'center',
      max: maxCount || 1,
      min: 0,
      orient: 'horizontal',
      textStyle: { color: axisColor, fontSize: 11 },
      top: 0,
    },
    xAxis: {
      axisLabel: { color: axisColor, fontSize: 11 },
      axisLine: { lineStyle: { color: axisLineColor } },
      data: xCoords.map((x) => `${x}`),
      name: 'X (px)',
      nameTextStyle: { color: axisColor, fontSize: 11 },
      splitArea: {
        areaStyle: {
          color: dark
            ? ['rgba(148,163,184,0.02)', 'rgba(148,163,184,0.05)']
            : ['rgba(15,23,42,0.01)', 'rgba(15,23,42,0.03)'],
        },
        show: true,
      },
      splitLine: { lineStyle: { color: splitColor } },
      type: 'category',
    },
    yAxis: {
      axisLabel: { color: axisColor, fontSize: 11 },
      axisLine: { lineStyle: { color: axisLineColor } },
      data: yCoords.map((y) => `${y}`),
      name: 'Y (px)',
      nameTextStyle: { color: axisColor, fontSize: 11 },
      splitArea: {
        areaStyle: {
          color: dark
            ? ['rgba(148,163,184,0.02)', 'rgba(148,163,184,0.05)']
            : ['rgba(15,23,42,0.01)', 'rgba(15,23,42,0.03)'],
        },
        show: true,
      },
      splitLine: { lineStyle: { color: splitColor } },
      type: 'category',
    },
  } as any;
});

async function syncChart() {
  if (!hasPoints.value) return;
  await nextTick();
  renderEcharts(chartOption.value as any, true);
}

async function load() {
  const url = pageUrl.value.trim();
  if (!url) {
    data.value = undefined;
    return;
  }
  loading.value = true;
  try {
    data.value = await fetchClick({
      gridSize: gridSize.value,
      pageUrl: url,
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
  if (topElements.value.length === 0) return;
  exportCsv(
    'click-top-elements',
    ['rank', 'elementXpath', 'count', 'percentage'],
    topElements.value.map((el) => [
      el.rank,
      el.elementXpath,
      el.count,
      el.pct.toFixed(2),
    ]),
  );
}

function onToolbarChange(payload: { endMs: number; startMs: number }) {
  range.value = { endMs: payload.endMs, startMs: payload.startMs };
  void load();
}

watch([chartOption, isDark], () => void syncChart());
</script>

<template>
  <Page auto-content-height>
    <!-- 顶部标题栏 -->
    <div class="mb-4 flex flex-wrap items-center justify-between gap-3">
      <div class="flex items-center gap-3">
        <div
          class="bg-primary/10 text-primary flex size-9 items-center justify-center rounded-lg"
        >
          <IconifyIcon class="size-5" icon="lucide:flame" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.clickHeatmap') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ pageUrl || $t('page.analytics.inputPageUrlFirst') }}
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
        <a-button :disabled="!pageUrl" :loading="loading" @click="load">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:refresh-cw" />
          </template>
        </a-button>
        <a-button :disabled="topElements.length === 0" @click="handleExport">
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
      <div class="flex min-w-[260px] flex-1 items-center gap-2">
        <span class="text-muted-foreground shrink-0 text-xs font-medium">
          {{ $t('page.analytics.pageUrl') }}
        </span>
        <a-auto-complete
          v-model:value="pageUrl"
          :options="urlOptions"
          class="min-w-0 flex-1"
          filter-option
          size="small"
          @select="load"
        >
          <a-input
            :placeholder="$t('page.analytics.pageUrlPlaceholder')"
            allow-clear
            size="small"
            @press-enter="load"
          />
        </a-auto-complete>
      </div>

      <div class="flex items-center gap-2">
        <span class="text-muted-foreground shrink-0 text-xs font-medium">
          {{ $t('page.analytics.gridSize') }}
        </span>
        <div
          class="border-border/70 bg-muted/40 inline-flex items-center rounded-lg border p-0.5"
        >
          <button
            v-for="size in gridPresets"
            :key="size"
            :class="
              gridSize === size
                ? 'bg-primary text-primary-foreground shadow-sm'
                : 'text-muted-foreground hover:text-foreground'
            "
            class="cursor-pointer rounded-md px-2 py-1 text-xs font-medium tabular-nums transition-all"
            type="button"
            @click="
              gridSize = size;
              if (pageUrl) load();
            "
          >
            {{ size }}px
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
            {{ $t('page.analytics.totalClicks') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:mouse-pointer-click" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(data?.totalClicks ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.heatmapPoints') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:flame" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ Number(data?.points?.length ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.topClickedElements') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-violet-500/10 text-violet-500 dark:bg-violet-500/15 dark:text-violet-400"
          >
            <IconifyIcon class="size-4" icon="lucide:list-ordered" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ topElements.length }}
        </div>
      </div>
    </div>

    <!-- 热力图卡片 -->
    <div
      class="border-border/70 bg-card relative mb-4 overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.clickHeatmap') }}
        </span>
      </div>
      <div class="p-4">
        <div
          v-show="!loading && !hasPoints"
          class="flex h-[320px] items-center justify-center"
        >
          <a-empty
            :description="
              pageUrl
                ? $t('page.analytics.noData')
                : $t('page.analytics.inputPageUrlFirst')
            "
          />
        </div>
        <div v-show="loading || hasPoints" class="h-[400px] w-full">
          <EchartsUI ref="chartRef" height="100%" width="100%" />
        </div>
      </div>
    </div>

    <!-- 元素点击 TOP -->
    <div
      v-if="topElements.length > 0"
      class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm"
    >
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.topClickedElements') }}
        </span>
      </div>
      <div class="p-3">
        <vxe-table
          :column-config="{ resizable: true }"
          :data="topElements"
          :row-config="{ keyField: 'elementXpath' }"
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
          <vxe-column
            :min-width="220"
            :title="$t('page.analytics.elementXpath')"
            field="elementXpath"
          />
          <vxe-column
            :title="$t('page.analytics.clickCount')"
            :width="120"
            align="right"
            field="count"
          />
          <vxe-column
            :title="$t('page.analytics.percentage')"
            :width="160"
            align="right"
          >
            <template #default="{ row }">
              <div class="flex items-center justify-end gap-2">
                <div class="bg-muted/40 h-1.5 w-16 overflow-hidden rounded-full">
                  <div
                    :style="{ width: `${Math.min(row.pct, 100)}%` }"
                    class="h-full rounded-full bg-blue-500"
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
