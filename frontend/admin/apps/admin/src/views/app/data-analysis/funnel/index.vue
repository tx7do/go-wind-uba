<script lang="ts" setup>
import type { ubaservicev1_FunnelResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { fetchFunnel, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';
import { useEventOptions } from '../components/use-event-options';

const { isDark } = usePreferences();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const viewMode = ref<'bars' | 'funnel'>('bars');

// 漏斗步骤（默认示例，可增删、排序）
const steps = ref<string[]>([
  'app_launch',
  'view_home',
  'add_to_cart',
  'submit_order',
  'pay_success',
]);

const data = ref<ubaservicev1_FunnelResponse>();

// 转化窗口（毫秒），默认 30 分钟
const windowMs = ref(30 * 60 * 1000);
const windowOptions = computed(() => [
  { label: $t('page.analytics.window15m'), value: 15 * 60 * 1000 },
  { label: $t('page.analytics.window30m'), value: 30 * 60 * 1000 },
  { label: $t('page.analytics.window1h'), value: 60 * 60 * 1000 },
  { label: $t('page.analytics.window1d'), value: 24 * 60 * 60 * 1000 },
]);

// 事件下拉数据源（Schema + 实际已上报事件，兼容 Doris / ClickHouse）
const { eventOptions } = useEventOptions();

const STEP_COLORS = [
  '#3b82f6',
  '#2563eb',
  '#06b6d4',
  '#14b8a6',
  '#10b981',
  '#8b5cf6',
  '#f59e0b',
];

const normalizedSteps = computed(() => {
  const list = data.value?.steps ?? [];
  const maxCount = Math.max(
    ...list.map((s) => Number(s.count ?? 0)),
    Number(data.value?.enteredUsers ?? 0),
    1,
  );
  return list.map((s, idx) => {
    const count = Number(s.count ?? 0);
    const prevCount =
      idx > 0 ? Number(list[idx - 1]?.count ?? 0) : count;
    const dropOff = idx > 0 ? Math.max(prevCount - count, 0) : 0;
    const dropOffRate =
      idx > 0 && prevCount > 0 ? (dropOff / prevCount) * 100 : 0;
    const stepConvPct = Number(s.conversionRate ?? 0) * 100;
    const overallPct =
      s.overallRate !== undefined && s.overallRate !== null
        ? Number(s.overallRate) * 100
        : (count / maxCount) * 100;
    const widthPct = maxCount > 0 ? Math.max((count / maxCount) * 100, count > 0 ? 4 : 0) : 0;
    return {
      color: STEP_COLORS[idx % STEP_COLORS.length],
      count,
      dropOff,
      dropOffRate,
      eventName: s.eventName || '',
      overallPct,
      stepConvPct,
      stepIndex: Number(s.stepIndex ?? idx + 1),
      widthPct,
    };
  });
});

const hasData = computed(() => normalizedSteps.value.length > 0);
const overallPct = computed(
  () => Number(data.value?.overallConversion ?? 0) * 100,
);
const totalDropOff = computed(() =>
  Math.max(
    Number(data.value?.enteredUsers ?? 0) -
      Number(data.value?.completedUsers ?? 0),
    0,
  ),
);
const activeWindowLabel = computed(
  () =>
    windowOptions.value.find((w) => w.value === windowMs.value)?.label ?? '',
);

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const funnelOption = computed(() => {
  const dark = isDark.value;
  const textColor = dark ? '#e2e8f0' : '#1e293b';
  const mutedColor = dark ? '#94a3b8' : '#64748b';
  const cardBg = dark ? '#111827' : '#ffffff';
  const maxVal = Math.max(...normalizedSteps.value.map((s) => s.count), 1);

  const baseSeriesConfig = {
    bottom: 20,
    gap: 6,
    left: '14%',
    max: maxVal,
    maxSize: '86%',
    min: 0,
    minSize: '28%',
    sort: 'none',
    top: 20,
    type: 'funnel',
    width: '56%',
  };

  return {
    animationDuration: 450,
    animationEasing: 'cubicOut',
    series: [
      {
        ...baseSeriesConfig,
        data: normalizedSteps.value.map((s, idx) => ({
          itemStyle: {
            borderColor: cardBg,
            borderRadius: 6,
            borderWidth: 2,
            color: {
              colorStops: [
                { color: s.color, offset: 0 },
                { color: `${s.color}bb`, offset: 1 },
              ],
              type: 'linear',
              x: 0,
              x2: 1,
              y: 0,
              y2: 0,
            },
          },
          name: `${s.stepIndex}. ${s.eventName}`,
          overallPct: s.overallPct,
          stepConvPct: s.stepConvPct,
          value: s.count,
          z: idx,
        })),
        emphasis: {
          itemStyle: {
            shadowBlur: 18,
            shadowColor: dark ? 'rgba(59,130,246,0.35)' : 'rgba(59,130,246,0.22)',
          },
        },
        label: {
          color: '#ffffff',
          fontSize: 12,
          fontWeight: 600,
          formatter: (p: any) =>
            `${p.name}   ${Number(p.value ?? 0).toLocaleString()}`,
          position: 'inside',
          show: true,
        },
        labelLine: { show: false },
      },
      {
        ...baseSeriesConfig,
        data: normalizedSteps.value.map((s, idx) => ({
          name: s.eventName,
          overallPct: s.overallPct,
          stepConvPct: s.stepConvPct,
          stepIndex: s.stepIndex,
          value: s.count,
          isFirst: idx === 0,
        })),
        itemStyle: {
          borderWidth: 0,
          color: 'transparent',
        },
        label: {
          formatter: (p: any) => {
            const d = p.data;
            if (d.isFirst) {
              return `{pct|100.0%}  {sub|基准}`;
            }
            return `{pct|${d.overallPct.toFixed(1)}%}  {sub|步间 ${d.stepConvPct.toFixed(1)}%}`;
          },
          position: 'right',
          rich: {
            pct: {
              color: textColor,
              fontSize: 12,
              fontWeight: 600,
            },
            sub: {
              color: mutedColor,
              fontSize: 11,
            },
          },
          show: true,
        },
        labelLine: {
          length: 22,
          lineStyle: {
            color: dark ? '#334155' : '#cbd5e1',
            type: 'dashed',
          },
        },
        silent: true,
        tooltip: { show: false },
      },
    ],
    tooltip: {
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      extraCssText: dark
        ? 'box-shadow: 0 12px 28px rgba(0,0,0,0.45); border-radius: 8px; padding: 10px 12px;'
        : 'box-shadow: 0 12px 28px rgba(15,23,42,0.10); border-radius: 8px; padding: 10px 12px;',
      formatter: (p: any) => {
        const idx = p.dataIndex;
        const step = normalizedSteps.value[idx];
        const conv = step ? `${step.stepConvPct.toFixed(1)}%` : '-';
        const overall = step ? `${step.overallPct.toFixed(1)}%` : '-';
        return `<div style="font-size:12px;line-height:1.7;">
          <div style="font-weight:600;margin-bottom:4px;">${p.name}</div>
          <div style="color:${mutedColor};">用户数：<b style="color:${textColor};font-variant-numeric:tabular-nums;">${Number(p.value ?? 0).toLocaleString()}</b></div>
          <div style="color:${mutedColor};">步间转化：<b style="color:${textColor};font-variant-numeric:tabular-nums;">${conv}</b></div>
          <div style="color:${mutedColor};">整体转化：<b style="color:${textColor};font-variant-numeric:tabular-nums;">${overall}</b></div>
        </div>`;
      },
      textStyle: { color: textColor, fontSize: 12 },
      trigger: 'item',
    },
  } as any;
});

async function syncChart() {
  if (viewMode.value !== 'funnel' || !hasData.value) return;
  await nextTick();
  renderEcharts(funnelOption.value as any, true);
}

watch([funnelOption, isDark, viewMode], () => {
  void syncChart();
});

async function load() {
  const cleanSteps = steps.value.map((s) => s.trim()).filter(Boolean);
  if (cleanSteps.length < 2) return;
  loading.value = true;
  try {
    data.value = await fetchFunnel({
      steps: cleanSteps,
      timeRange: range.value,
      windowMs: windowMs.value,
    });
  } catch {
    data.value = undefined;
  } finally {
    loading.value = false;
    void syncChart();
  }
}

void load();

function handleExport() {
  const resp = data.value;
  if (!resp) return;
  exportCsv(
    'funnel',
    ['step', 'event', 'count', 'conversionRate', 'overallRate'],
    (resp.steps || []).map((step) => [
      step.stepIndex,
      step.eventName,
      step.count,
      step.conversionRate,
      step.overallRate,
    ]),
  );
}

function onToolbarChange(payload: { endMs: number; startMs: number }) {
  range.value = { endMs: payload.endMs, startMs: payload.startMs };
  void load();
}

function addStep() {
  steps.value.push('');
}

function removeStep(index: number) {
  if (steps.value.length > 2) {
    steps.value.splice(index, 1);
  }
}

function moveStep(index: number, delta: -1 | 1) {
  const target = index + delta;
  if (target < 0 || target >= steps.value.length) return;
  const list = [...steps.value];
  const [item] = list.splice(index, 1);
  list.splice(target, 0, item ?? '');
  steps.value = list;
}
</script>

<template>
  <Page auto-content-height>
    <!-- 顶部标题栏 -->
    <div class="mb-4 flex flex-wrap items-center justify-between gap-3">
      <div class="flex items-center gap-3">
        <div
          class="bg-primary/10 text-primary flex size-9 items-center justify-center rounded-lg"
        >
          <IconifyIcon class="size-5" icon="lucide:filter" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.funnel') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ $t('page.analytics.funnelSubtitle') }}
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

    <!-- 主工作区：左步骤构建器 / 右结果洞察 -->
    <div class="grid grid-cols-1 gap-4 xl:grid-cols-12">
      <!-- 左侧：漏斗步骤构建器（自然高度 + 粘性定位，消除底部空白） -->
      <div class="xl:col-span-4 xl:self-start xl:sticky xl:top-4">
        <div
          class="border-border/70 bg-card flex flex-col rounded-xl border p-4 shadow-sm"
        >
          <div class="mb-3 flex items-center justify-between">
            <div class="flex items-center gap-2">
              <span class="text-foreground text-sm font-semibold">
                {{ $t('page.analytics.funnelStepsTitle') }}
              </span>
              <span
                class="bg-muted/60 text-muted-foreground rounded-md px-1.5 py-0.5 text-[11px] font-medium tabular-nums"
              >
                {{ $t('page.analytics.funnelStepCount', { count: steps.length }) }}
              </span>
            </div>
            <a-button size="small" type="dashed" @click="addStep">
              <template #icon>
                <IconifyIcon class="size-3.5" icon="lucide:plus" />
              </template>
              {{ $t('page.analytics.addStep') }}
            </a-button>
          </div>

          <div class="relative space-y-2.5">
            <!-- 步骤串联虚线 -->
            <div
              v-if="steps.length > 1"
              class="border-border/70 pointer-events-none absolute top-5 bottom-5 left-[21px] border-l border-dashed"
            />
            <div
              v-for="(_step, index) in steps"
              :key="index"
              class="group border-border/60 bg-muted/20 hover:border-primary/40 relative flex items-center gap-2 rounded-lg border px-2.5 py-2 transition-colors"
            >
              <span
                :style="{
                  backgroundColor: `${STEP_COLORS[index % STEP_COLORS.length]}22`,
                  color: STEP_COLORS[index % STEP_COLORS.length],
                }"
                class="ring-card relative z-10 flex size-6 shrink-0 items-center justify-center rounded-full text-xs font-semibold tabular-nums ring-2"
              >
                {{ index + 1 }}
              </span>
              <a-auto-complete
                v-model:value="steps[index]"
                :options="eventOptions"
                :placeholder="$t('page.analytics.stepInputPlaceholder')"
                allow-clear
                class="min-w-0 flex-1"
                filter-option
                size="small"
              />
              <div
                class="flex shrink-0 items-center gap-0.5 opacity-45 transition-opacity group-hover:opacity-100"
              >
                <a-button
                  :disabled="index === 0"
                  :title="$t('page.analytics.moveUp')"
                  size="small"
                  type="text"
                  @click="moveStep(index, -1)"
                >
                  <template #icon>
                    <IconifyIcon class="size-3.5" icon="lucide:chevron-up" />
                  </template>
                </a-button>
                <a-button
                  :disabled="index === steps.length - 1"
                  :title="$t('page.analytics.moveDown')"
                  size="small"
                  type="text"
                  @click="moveStep(index, 1)"
                >
                  <template #icon>
                    <IconifyIcon class="size-3.5" icon="lucide:chevron-down" />
                  </template>
                </a-button>
                <a-button
                  v-if="steps.length > 2"
                  danger
                  size="small"
                  type="text"
                  @click="removeStep(index)"
                >
                  <template #icon>
                    <IconifyIcon class="size-3.5" icon="lucide:trash-2" />
                  </template>
                </a-button>
              </div>
            </div>
          </div>

          <div class="border-border/60 mt-4 space-y-3 border-t pt-3.5">
            <div class="flex items-center justify-between gap-2">
              <span class="text-muted-foreground text-xs font-medium">
                {{ $t('page.analytics.conversionWindow') }}
              </span>
              <a-select v-model:value="windowMs" class="w-32" size="small">
                <a-select-option
                  v-for="opt in windowOptions"
                  :key="opt.value"
                  :value="opt.value"
                >
                  {{ opt.label }}
                </a-select-option>
              </a-select>
            </div>
            <a-button
              :loading="loading"
              block
              type="primary"
              @click="load"
            >
              <template #icon>
                <IconifyIcon class="size-3.5" icon="lucide:play" />
              </template>
              {{ $t('page.analytics.runAnalysis') }}
            </a-button>
          </div>
        </div>
      </div>

      <!-- 右侧：KPI + 可视化转化图 + 明细表 -->
      <div class="flex min-w-0 flex-col gap-4 xl:col-span-8">
        <!-- 3 KPI 卡片 -->
        <div class="grid grid-cols-1 gap-3.5 sm:grid-cols-3">
          <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
            <div class="flex items-center justify-between">
              <span class="text-muted-foreground text-xs font-medium">
                {{ $t('page.analytics.enteredUsers') }}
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
              {{ Number(data?.enteredUsers ?? 0).toLocaleString() }}
            </div>
            <div
              class="border-border/50 text-muted-foreground mt-2.5 flex items-center justify-between border-t pt-2 text-[11px]"
            >
              <span>{{ $t('page.analytics.funnelStepsTitle') }}</span>
              <span class="text-foreground/80 font-medium tabular-nums">
                {{ $t('page.analytics.funnelStepCount', { count: steps.length }) }}
              </span>
            </div>
          </div>

          <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
            <div class="flex items-center justify-between">
              <span class="text-muted-foreground text-xs font-medium">
                {{ $t('page.analytics.completedUsers') }}
              </span>
              <span
                class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
              >
                <IconifyIcon class="size-4" icon="lucide:check-circle-2" />
              </span>
            </div>
            <div
              class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
            >
              {{ Number(data?.completedUsers ?? 0).toLocaleString() }}
            </div>
            <div
              class="border-border/50 text-muted-foreground mt-2.5 flex items-center justify-between border-t pt-2 text-[11px]"
            >
              <span>{{ $t('page.analytics.dropOff') }}</span>
              <span class="font-medium text-rose-500 tabular-nums">
                {{ totalDropOff.toLocaleString() }}
              </span>
            </div>
          </div>

          <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
            <div class="flex items-center justify-between">
              <span class="text-muted-foreground text-xs font-medium">
                {{ $t('page.analytics.overallConversion') }}
              </span>
              <span
                class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
              >
                <IconifyIcon class="size-4" icon="lucide:percent" />
              </span>
            </div>
            <div class="mt-2 flex items-baseline gap-2">
              <span
                class="text-foreground text-2xl font-semibold tracking-tight tabular-nums"
              >
                {{ overallPct.toFixed(2) }}%
              </span>
            </div>
            <div
              class="border-border/50 text-muted-foreground mt-2.5 flex items-center justify-between border-t pt-2 text-[11px]"
            >
              <span>{{ $t('page.analytics.conversionWindow') }}</span>
              <span class="text-foreground/80 font-medium">
                {{ activeWindowLabel }}
              </span>
            </div>
          </div>
        </div>

        <!-- 漏斗可视化卡片 -->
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
              {{ $t('page.analytics.funnel') }}
            </span>
            <div
              class="border-border/70 bg-muted/40 inline-flex items-center rounded-lg border p-0.5"
            >
              <button
                :class="
                  viewMode === 'bars'
                    ? 'bg-primary text-primary-foreground shadow-sm'
                    : 'text-muted-foreground hover:text-foreground'
                "
                class="inline-flex cursor-pointer items-center gap-1.5 rounded-md px-2.5 py-1 text-xs font-medium transition-all"
                type="button"
                @click="viewMode = 'bars'"
              >
                <IconifyIcon class="size-3.5" icon="lucide:bar-chart-horizontal" />
                <span>{{ $t('page.analytics.stepBarView') }}</span>
              </button>
              <button
                :class="
                  viewMode === 'funnel'
                    ? 'bg-primary text-primary-foreground shadow-sm'
                    : 'text-muted-foreground hover:text-foreground'
                "
                class="inline-flex cursor-pointer items-center gap-1.5 rounded-md px-2.5 py-1 text-xs font-medium transition-all"
                type="button"
                @click="viewMode = 'funnel'"
              >
                <IconifyIcon class="size-3.5" icon="lucide:filter" />
                <span>{{ $t('page.analytics.funnelChartView') }}</span>
              </button>
            </div>
          </div>

          <div class="p-4">
            <div
              v-show="!loading && !hasData"
              class="flex h-[280px] items-center justify-center"
            >
              <a-empty :description="$t('page.analytics.noFunnelData')" />
            </div>

            <!-- 阶梯转化视图（严格列对齐，简洁无杂讯） -->
            <div v-show="viewMode === 'bars' && hasData">
              <div
                class="text-muted-foreground mb-2.5 flex items-center gap-3 px-1 text-[11px] font-medium"
              >
                <div class="w-40 shrink-0">
                  {{ $t('page.analytics.eventName') }}
                </div>
                <div class="min-w-0 flex-1">
                  {{ $t('page.analytics.count') }}
                </div>
                <div class="w-24 shrink-0 text-right">
                  {{ $t('page.analytics.stepConversion') }}
                </div>
                <div class="w-16 shrink-0 text-right">
                  {{ $t('page.analytics.overallRate') }}
                </div>
              </div>

              <div class="relative space-y-2.5">
                <!-- 串联序号圆点的垂直细线 -->
                <div
                  v-if="normalizedSteps.length > 1"
                  class="border-border/60 pointer-events-none absolute top-5 bottom-5 left-[15px] border-l"
                />

                <div
                  v-for="(s, idx) in normalizedSteps"
                  :key="s.stepIndex"
                  class="hover:bg-muted/20 flex items-center gap-3 rounded-lg px-1 py-1.5 transition-colors"
                >
                  <!-- 序号 + 事件名 -->
                  <div class="flex w-40 shrink-0 items-center gap-2.5">
                    <span
                      :style="{
                        backgroundColor: `${s.color}22`,
                        color: s.color,
                      }"
                      class="ring-card relative z-10 flex size-6 shrink-0 items-center justify-center rounded-full text-xs font-semibold tabular-nums ring-2"
                    >
                      {{ s.stepIndex }}
                    </span>
                    <span
                      class="text-foreground truncate text-xs font-medium"
                      :title="s.eventName"
                    >
                      {{ s.eventName }}
                    </span>
                  </div>

                  <!-- 渐变条 -->
                  <div
                    class="border-border/40 bg-muted/35 relative h-7 min-w-0 flex-1 overflow-hidden rounded-md border"
                  >
                    <div
                      :style="{
                        width: `${s.widthPct}%`,
                        background: `linear-gradient(90deg, ${s.color}, ${s.color}cc)`,
                      }"
                      class="flex h-full items-center rounded-md px-2.5 transition-all duration-500"
                    >
                      <span
                        v-if="s.widthPct >= 14"
                        class="text-xs font-semibold text-white tabular-nums"
                      >
                        {{ s.count.toLocaleString() }}
                      </span>
                    </div>
                    <span
                      v-if="s.widthPct < 14"
                      class="text-foreground absolute inset-y-0 left-2 flex items-center text-xs font-semibold tabular-nums"
                    >
                      {{ s.count.toLocaleString() }}
                    </span>
                  </div>

                  <!-- 步间转化 -->
                  <div class="w-24 shrink-0 text-right">
                    <span
                      v-if="idx === 0"
                      class="text-muted-foreground text-xs tabular-nums"
                    >
                      —
                    </span>
                    <span
                      v-else
                      :class="
                        s.dropOff > 0
                          ? 'bg-rose-500/10 text-rose-400'
                          : 'bg-emerald-500/10 text-emerald-400'
                      "
                      class="inline-block rounded px-1.5 py-0.5 text-[11px] font-medium tabular-nums"
                    >
                      {{ s.stepConvPct.toFixed(1) }}%
                    </span>
                  </div>

                  <!-- 整体转化 -->
                  <div
                    class="text-foreground w-16 shrink-0 text-right text-xs font-semibold tabular-nums"
                  >
                    {{ s.overallPct.toFixed(1) }}%
                  </div>
                </div>
              </div>
            </div>

            <!-- ECharts 漏斗图视图 -->
            <div
              v-show="viewMode === 'funnel' && (loading || hasData)"
              class="h-[340px] w-full"
            >
              <EchartsUI ref="chartRef" height="100%" width="100%" />
            </div>
          </div>
        </div>

        <!-- 步骤明细表 -->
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
              :data="normalizedSteps"
              :row-config="{ keyField: 'stepIndex' }"
              border="inner"
              round
              show-overflow
              size="small"
            >
              <vxe-column
                :title="$t('page.analytics.funnelStep')"
                :width="72"
                align="center"
                field="stepIndex"
              />
              <vxe-column
                :min-width="150"
                :title="$t('page.analytics.eventName')"
                field="eventName"
              />
              <vxe-column
                :title="$t('page.analytics.count')"
                :width="110"
                align="right"
                field="count"
              />
              <vxe-column
                :title="$t('page.analytics.stepConversion')"
                :width="130"
                align="right"
              >
                <template #default="{ row }">
                  <span class="font-medium tabular-nums">
                    {{ row.stepConvPct.toFixed(2) }}%
                  </span>
                </template>
              </vxe-column>
              <vxe-column
                :title="$t('page.analytics.overallRate')"
                :width="130"
                align="right"
              >
                <template #default="{ row }">
                  <span class="font-semibold tabular-nums text-primary">
                    {{ row.overallPct.toFixed(2) }}%
                  </span>
                </template>
              </vxe-column>
              <vxe-column
                :title="$t('page.analytics.dropOff')"
                :width="120"
                align="right"
              >
                <template #default="{ row }">
                  <span
                    v-if="row.dropOff > 0"
                    class="text-rose-500 tabular-nums"
                  >
                    -{{ row.dropOff.toLocaleString() }} ({{ row.dropOffRate.toFixed(1) }}%)
                  </span>
                  <span v-else class="text-muted-foreground">-</span>
                </template>
              </vxe-column>
            </vxe-table>
          </div>
        </div>
      </div>
    </div>
  </Page>
</template>
