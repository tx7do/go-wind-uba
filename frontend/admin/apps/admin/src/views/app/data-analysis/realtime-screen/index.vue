<script lang="ts" setup>
import type {
  ubaservicev1_BehaviorEvent,
  ubaservicev1_GroupByResponse,
  ubaservicev1_RiskEvent,
} from '#/generated/api/admin/service/v1';

import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';
import { useAccessStore } from '@vben/stores';

import dayjs from 'dayjs';

import {
  fetchEventTrend,
  fetchGroupBy,
  fetchListBehaviorEvents,
  fetchListRiskEvents,
  PaginationQuery,
} from '#/api';
import { $t } from '#/locales';
import { globalSSEClient } from '#/transport/sse';

// 列表/KPI 走后端 SSE 推送（服务端按订阅者权限轮询搬运，快照语义），
// REST 轮询降级为兜底：连续 10 秒没收到推送（SSE 未连通/断流）时本计时器接管。
// 图表数据仍 30 秒刷新一次（高频聚合查询不进推送）。
const POLL_INTERVAL = 5000;
const CHART_INTERVAL = 30_000;
const SSE_STALE_MS = 10_000;
const SUBSCRIBE_HEARTBEAT_MS = 4 * 60 * 1000;

const REALTIME_EVENT = 'realtime_lists';

const riskLevelToColor: Record<string, string> = {
  CRITICAL: '#ef4444',
  HIGH: '#f43f5e',
  LOW: '#64748b',
  MEDIUM: '#f59e0b',
};

const { isDark } = usePreferences();

// ============ 实时时钟 ============
const nowText = ref(dayjs().format('YYYY-MM-DD HH:mm:ss'));
const refreshing = ref(false);

// ============ 列表 + KPI 数据 ============
const recentEvents = ref<ubaservicev1_BehaviorEvent[]>([]);
const recentRisks = ref<ubaservicev1_RiskEvent[]>([]);
const todayEventCount = ref(0);
const onlineSessions = ref(0);
const riskAlerts = ref(0);
const eventsPerMinute = ref(0);
const highRiskCount = ref(0);

// ============ 图表数据 ============
const platformResp = ref<ubaservicev1_GroupByResponse>();
const channelResp = ref<ubaservicev1_GroupByResponse>();
const trendPoints = ref<{ ts: number; value: number }[]>([]);

// ============ ECharts 实例 ============
const trendRef = ref<EchartsUIType>();
const platformRef = ref<EchartsUIType>();
const channelRef = ref<EchartsUIType>();
const { renderEcharts: renderTrend } = useEcharts(trendRef);
const { renderEcharts: renderPlatform } = useEcharts(platformRef);
const { renderEcharts: renderChannel } = useEcharts(channelRef);

let pollTimer: null | ReturnType<typeof setInterval> = null;
let chartTimer: null | ReturnType<typeof setInterval> = null;
let heartbeatTimer: null | ReturnType<typeof setInterval> = null;
let clockTimer: null | ReturnType<typeof setInterval> = null;
let lastPushAt = 0;

function normalizeRiskLevel(level?: string): string {
  const upper = (level || 'LOW').toUpperCase();
  if (upper in riskLevelToColor) return upper;
  return 'LOW';
}

function isHighOrCritical(level?: string): boolean {
  const norm = normalizeRiskLevel(level);
  return norm === 'HIGH' || norm === 'CRITICAL';
}

function updateDerivedMetrics() {
  const now = Date.now();
  const oneMinAgo = now - 60 * 1000;
  const thirtyMinAgo = now - 30 * 60 * 1000;

  eventsPerMinute.value = recentEvents.value.filter(
    (e) => Number(e.eventTs ?? 0) >= oneMinAgo,
  ).length;

  const recent = recentEvents.value.filter(
    (e) => Number(e.eventTs ?? 0) >= thirtyMinAgo,
  );
  onlineSessions.value = new Set(
    recent.map((e) => e.sessionId).filter(Boolean),
  ).size;

  highRiskCount.value = recentRisks.value.filter((r) =>
    isHighOrCritical(r.riskLevel),
  ).length;
}

// ============ SSE 订阅（列表 + KPI 的主通道）============
type RealtimeListsPayload = {
  events?: { items?: ubaservicev1_BehaviorEvent[]; total?: number | string };
  risks?: { items?: ubaservicev1_RiskEvent[]; total?: number | string };
};

function handleRealtimeLists(payload: RealtimeListsPayload | unknown) {
  const data = payload as RealtimeListsPayload;
  if (!data || typeof data !== 'object') return;
  lastPushAt = Date.now();
  if (data.events) {
    recentEvents.value = (data.events.items ?? []).slice(0, 30);
    todayEventCount.value = Number(data.events.total ?? 0);
  }
  if (data.risks) {
    recentRisks.value = (data.risks.items ?? []).slice(0, 20);
    riskAlerts.value = Number(data.risks.total ?? 0);
  }
  updateDerivedMetrics();
}

async function callRealtimeScreen(
  action: 'subscribe' | 'unsubscribe',
): Promise<void> {
  const accessStore = useAccessStore();
  const token = accessStore.accessToken;
  const apiBase = (import.meta.env.VITE_GLOB_API_URL ?? '').replace(/\/$/, '');
  try {
    await fetch(`${apiBase}/admin/v1/realtime-screen/${action}`, {
      headers: token ? { Authorization: `Bearer ${token}` } : undefined,
      method: 'POST',
    });
  } catch (error) {
    console.warn(`[realtime-screen] ${action} failed`, error);
  }
}

// ============ 列表 + KPI 刷新（SSE 不可用时的兜底）============
async function refreshLists(force = false) {
  if (!force && lastPushAt > 0 && Date.now() - lastPushAt < SSE_STALE_MS) return;
  try {
    const [evResp, riskResp] = await Promise.all([
      fetchListBehaviorEvents(
        new PaginationQuery({
          orderBy: ['-event_ts'],
          paging: { page: 1, pageSize: 50 },
        }),
      ),
      fetchListRiskEvents(
        new PaginationQuery({
          orderBy: ['-occur_time'],
          paging: { page: 1, pageSize: 50 },
        }),
      ),
    ]);
    recentEvents.value = (evResp.items ?? []).slice(0, 30);
    todayEventCount.value = Number(evResp.total ?? 0);
    recentRisks.value = (riskResp.items ?? []).slice(0, 20);
    riskAlerts.value = Number(riskResp.total ?? 0);
    updateDerivedMetrics();
  } catch {
    // 轮询失败静默，下次重试
  }
}

// ============ 图表刷新（低频聚合）============
async function refreshCharts() {
  const now = Date.now();
  await Promise.allSettled([
    fetchEventTrend({
      granularity: 'HOUR',
      queries: [],
      timeRange: { endMs: now, startMs: now - 60 * 60 * 1000 },
    })
      .then((resp) => {
        trendPoints.value = (resp.points ?? []).map((p) => ({
          ts: Number(p.timestamp ?? 0),
          value: Number(p.value ?? 0),
        }));
      })
      .catch(() => {}),
    fetchGroupBy({
      dimension: 'platform',
      metric: 'COUNT',
      timeRange: { endMs: now, startMs: now - 24 * 60 * 60 * 1000 },
      topN: 8,
    })
      .then((resp) => {
        platformResp.value = resp;
      })
      .catch(() => {}),
    fetchGroupBy({
      dimension: 'channel',
      metric: 'COUNT',
      timeRange: { endMs: now, startMs: now - 24 * 60 * 60 * 1000 },
      topN: 8,
    })
      .then((resp) => {
        channelResp.value = resp;
      })
      .catch(() => {}),
  ]);
}

async function manualRefresh() {
  refreshing.value = true;
  try {
    await Promise.allSettled([refreshLists(true), refreshCharts()]);
  } finally {
    refreshing.value = false;
  }
}

// ============ 图表 option ============
const palette = [
  '#06b6d4',
  '#8b5cf6',
  '#10b981',
  '#f59e0b',
  '#f43f5e',
  '#3b82f6',
  '#ec4899',
  '#14b8a6',
];

const platformTotal = computed(() =>
  (platformResp.value?.buckets ?? []).reduce(
    (sum, b) => sum + Number(b.value ?? 0),
    0,
  ),
);

const channelTotal = computed(() =>
  (channelResp.value?.buckets ?? []).reduce(
    (sum, b) => sum + Number(b.value ?? 0),
    0,
  ),
);

const trendOption = computed(() => {
  const dark = isDark.value;
  const axisColor = dark ? '#94a3b8' : '#64748b';
  const splitColor = dark
    ? 'rgba(148, 163, 184, 0.10)'
    : 'rgba(15, 23, 42, 0.06)';
  const axisLineColor = dark ? '#263349' : '#e2e8f0';

  return {
    animationDuration: 450,
    grid: { bottom: 28, containLabel: true, left: 16, right: 20, top: 20 },
    series: [
      {
        areaStyle: {
          color: {
            colorStops: [
              { color: 'rgba(6, 182, 212, 0.28)', offset: 0 },
              { color: 'rgba(6, 182, 212, 0.02)', offset: 1 },
            ],
            type: 'linear',
            x: 0,
            x2: 0,
            y: 0,
            y2: 1,
          },
        },
        data: trendPoints.value.map((p) => p.value),
        itemStyle: { color: '#06b6d4' },
        lineStyle: { color: '#06b6d4', width: 2.5 },
        showSymbol: trendPoints.value.length <= 12,
        smooth: true,
        symbol: 'circle',
        symbolSize: 6,
        type: 'line',
      },
    ],
    tooltip: {
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: { color: axisColor, fontSize: 11, margin: 10 },
      axisLine: { lineStyle: { color: axisLineColor } },
      axisTick: { show: false },
      boundaryGap: false,
      data: trendPoints.value.map((p) => dayjs(p.ts).format('HH:mm')),
      type: 'category',
    },
    yAxis: {
      axisLabel: { color: axisColor, fontSize: 11 },
      minInterval: 1,
      splitLine: { lineStyle: { color: splitColor, type: 'dashed' } },
      type: 'value',
    },
  };
});

function pieOption(resp: typeof platformResp.value) {
  const dark = isDark.value;
  const axisColor = dark ? '#94a3b8' : '#64748b';
  const borderColor = dark ? '#111827' : '#ffffff';
  const buckets = resp?.buckets ?? [];

  return {
    animationDuration: 450,
    color: palette,
    legend: {
      bottom: 0,
      icon: 'circle',
      itemGap: 12,
      itemHeight: 8,
      itemWidth: 8,
      left: 'center',
      textStyle: { color: axisColor, fontSize: 11 },
      type: 'scroll',
    },
    series: [
      {
        avoidLabelOverlap: true,
        center: ['50%', '43%'],
        data:
          buckets.length > 0
            ? buckets.map((b) => ({
                name: b.label || 'unknown',
                value: Number(b.value ?? 0),
              }))
            : [{ name: $t('page.analytics.noData'), value: 0 }],
        itemStyle: { borderColor, borderRadius: 4, borderWidth: 2 },
        label: { show: false },
        radius: ['52%', '74%'],
        type: 'pie',
      },
    ],
    tooltip: {
      backgroundColor: dark ? '#161f30' : '#ffffff',
      borderColor: dark ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      textStyle: { color: dark ? '#f8fafc' : '#0f172a', fontSize: 12 },
      trigger: 'item',
    },
  };
}

const platformOption = computed(() => pieOption(platformResp.value));
const channelOption = computed(() => pieOption(channelResp.value));

// 风险等级分布（统一大写归并，避免 high/HIGH 重复）
const riskLevelDist = computed(() => {
  const map: Record<string, number> = {
    CRITICAL: 0,
    HIGH: 0,
    LOW: 0,
    MEDIUM: 0,
  };
  for (const r of recentRisks.value) {
    const lv = normalizeRiskLevel(r.riskLevel);
    map[lv] = (map[lv] ?? 0) + 1;
  }
  return map;
});

const riskTotal = computed(() =>
  Object.values(riskLevelDist.value).reduce((a, b) => a + b, 0),
);

// 风险类型 TOP5
const riskTypeTop = computed(() => {
  const map: Record<string, number> = {};
  for (const r of recentRisks.value) {
    const t = r.riskType || 'unknown';
    map[t] = (map[t] ?? 0) + 1;
  }
  return Object.entries(map)
    .sort((a, b) => b[1] - a[1])
    .slice(0, 5);
});

async function syncAllCharts() {
  await nextTick();
  renderTrend(trendOption.value as any, true);
  renderPlatform(platformOption.value as any, true);
  renderChannel(channelOption.value as any, true);
}

watch([trendOption, platformOption, channelOption, isDark], () => {
  void syncAllCharts();
});

onMounted(() => {
  void refreshLists();
  void refreshCharts();
  globalSSEClient.on(REALTIME_EVENT, handleRealtimeLists);
  void callRealtimeScreen('subscribe');
  heartbeatTimer = setInterval(
    () => void callRealtimeScreen('subscribe'),
    SUBSCRIBE_HEARTBEAT_MS,
  );
  pollTimer = setInterval(() => void refreshLists(), POLL_INTERVAL);
  chartTimer = setInterval(() => void refreshCharts(), CHART_INTERVAL);
  clockTimer = setInterval(() => {
    nowText.value = dayjs().format('YYYY-MM-DD HH:mm:ss');
  }, 1000);
});

onBeforeUnmount(() => {
  if (pollTimer) clearInterval(pollTimer);
  if (chartTimer) clearInterval(chartTimer);
  if (heartbeatTimer) clearInterval(heartbeatTimer);
  if (clockTimer) clearInterval(clockTimer);
  globalSSEClient.off(REALTIME_EVENT, handleRealtimeLists);
  void callRealtimeScreen('unsubscribe');
});

function formatTime(ts?: number | string) {
  if (!ts) return '';
  return dayjs(typeof ts === 'number' ? ts : Number(ts)).format('HH:mm:ss');
}

function formatRiskTime(occurTime: unknown): string {
  if (!occurTime) return '';
  if (typeof occurTime === 'string' || typeof occurTime === 'number') {
    const d = dayjs(occurTime);
    return d.isValid() ? d.format('HH:mm:ss') : '';
  }
  if (typeof occurTime === 'object' && occurTime !== null && 'seconds' in occurTime) {
    const sec = Number((occurTime as { seconds?: number | string }).seconds ?? 0);
    return sec > 0 ? dayjs(sec * 1000).format('HH:mm:ss') : '';
  }
  return '';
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
          <IconifyIcon class="size-5" icon="lucide:monitor-dot" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.realtimeScreen') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ $t('page.analytics.eventCount') }} ·
            {{ $t('page.analytics.onlineSessions') }} ·
            {{ $t('page.analytics.riskAlerts') }}
          </p>
        </div>
      </div>
      <div class="flex items-center gap-2.5">
        <span
          class="border-emerald-500/20 bg-emerald-500/10 flex items-center gap-2 rounded-full border px-3 py-1 text-xs font-medium text-emerald-500 tabular-nums dark:text-emerald-400"
        >
          <span
            class="inline-block size-2 animate-pulse rounded-full bg-emerald-500 dark:bg-emerald-400"
          ></span>
          {{ nowText }}
        </span>
        <a-button :loading="refreshing" size="small" @click="manualRefresh">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:refresh-cw" />
          </template>
        </a-button>
      </div>
    </div>

    <!-- KPI 区（4 项核心指标）-->
    <div class="mb-4 grid grid-cols-1 gap-3.5 sm:grid-cols-2 lg:grid-cols-4">
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.eventCount') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:activity" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ todayEventCount.toLocaleString() }}
        </div>
        <div class="text-muted-foreground mt-1 text-xs tabular-nums">
          {{ $t('page.analytics.eventsPerMinute') }}: {{ eventsPerMinute }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.onlineSessions') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:users" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ onlineSessions.toLocaleString() }}
        </div>
        <div class="text-muted-foreground mt-1 text-xs">30min</div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.riskAlerts') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-rose-500/10 text-rose-500 dark:bg-rose-500/15 dark:text-rose-400"
          >
            <IconifyIcon class="size-4" icon="lucide:shield-alert" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ riskAlerts.toLocaleString() }}
        </div>
        <div
          class="mt-1 text-xs font-medium tabular-nums"
          :class="highRiskCount > 0 ? 'text-rose-500 dark:text-rose-400' : 'text-muted-foreground'"
        >
          {{ $t('page.analytics.highRisk') }}: {{ highRiskCount }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.eventsPerMinute') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-violet-500/10 text-violet-500 dark:bg-violet-500/15 dark:text-violet-400"
          >
            <IconifyIcon class="size-4" icon="lucide:zap" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ eventsPerMinute.toLocaleString() }}
        </div>
        <div class="text-muted-foreground mt-1 text-xs">realtime</div>
      </div>
    </div>

    <!-- 事件趋势折线（近 1 小时）-->
    <div
      class="border-border/70 bg-card mb-4 overflow-hidden rounded-xl border shadow-sm"
    >
      <div class="border-border/60 flex items-center justify-between border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.eventTrend') }}（1h）
        </span>
      </div>
      <div class="p-4">
        <div class="h-[240px] w-full">
          <EchartsUI ref="trendRef" height="100%" width="100%" />
        </div>
      </div>
    </div>

    <!-- 分布图 + 风控统计 -->
    <div class="mb-4 grid grid-cols-1 gap-4 lg:grid-cols-3">
      <!-- 平台分布 -->
      <div
        class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm"
      >
        <div class="border-border/60 border-b px-4 py-3">
          <span class="text-foreground text-sm font-semibold">
            {{ $t('page.analytics.platformDistribution') }}
          </span>
        </div>
        <div class="relative p-4">
          <div class="h-[240px] w-full">
            <EchartsUI ref="platformRef" height="100%" width="100%" />
          </div>
          <div
            class="pointer-events-none absolute inset-x-0 top-[43%] flex -translate-y-1/2 flex-col items-center justify-center"
          >
            <span class="text-foreground text-xl font-semibold tabular-nums">
              {{ platformTotal.toLocaleString() }}
            </span>
          </div>
        </div>
      </div>

      <!-- 访问来源 -->
      <div
        class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm"
      >
        <div class="border-border/60 border-b px-4 py-3">
          <span class="text-foreground text-sm font-semibold">
            {{ $t('page.analytics.accessSource') }}
          </span>
        </div>
        <div class="relative p-4">
          <div class="h-[240px] w-full">
            <EchartsUI ref="channelRef" height="100%" width="100%" />
          </div>
          <div
            class="pointer-events-none absolute inset-x-0 top-[43%] flex -translate-y-1/2 flex-col items-center justify-center"
          >
            <span class="text-foreground text-xl font-semibold tabular-nums">
              {{ channelTotal.toLocaleString() }}
            </span>
          </div>
        </div>
      </div>

      <!-- 风险等级分布 -->
      <div
        class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm"
      >
        <div class="border-border/60 flex items-center justify-between border-b px-4 py-3">
          <span class="text-foreground text-sm font-semibold">
            {{ $t('page.analytics.riskLevelDist') }}
          </span>
          <span class="text-muted-foreground text-xs tabular-nums">
            {{ riskTotal }}
          </span>
        </div>
        <div class="flex flex-col justify-center space-y-4 p-5">
          <div
            v-for="(cnt, lv) in riskLevelDist"
            :key="lv"
            class="flex items-center gap-3"
          >
            <span
              class="inline-block size-2.5 shrink-0 rounded-full"
              :style="{ background: riskLevelToColor[lv] ?? '#64748b' }"
            ></span>
            <span class="text-muted-foreground w-20 text-xs font-medium">
              {{ lv }}
            </span>
            <div class="bg-muted/60 h-2 flex-1 overflow-hidden rounded-full">
              <div
                class="h-2 rounded-full transition-all duration-300"
                :style="{
                  width: `${riskTotal > 0 ? (cnt / riskTotal) * 100 : 0}%`,
                  background: riskLevelToColor[lv] ?? '#64748b',
                }"
              ></div>
            </div>
            <span
              class="text-foreground w-8 text-right text-xs font-semibold tabular-nums"
            >
              {{ cnt }}
            </span>
          </div>
        </div>
      </div>
    </div>

    <!-- 实时流（事件 + 风险 + 风险类型 TOP）-->
    <div class="grid grid-cols-1 gap-4 lg:grid-cols-3">
      <!-- 实时事件流 -->
      <div
        class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm"
      >
        <div class="border-border/60 flex items-center justify-between border-b px-4 py-3">
          <span class="text-foreground text-sm font-semibold">
            {{ $t('page.analytics.recentEvents') }}
          </span>
          <span class="text-muted-foreground text-xs tabular-nums">
            {{ recentEvents.length }}
          </span>
        </div>
        <div class="max-h-72 space-y-2 overflow-y-auto p-3">
          <div
            v-for="(ev, idx) in recentEvents"
            :key="idx"
            class="border-border/50 bg-background/60 flex items-center justify-between rounded-lg border px-3 py-2 text-xs transition-colors hover:border-cyan-500/40"
          >
            <div class="flex items-center gap-2 overflow-hidden">
              <span class="truncate font-medium text-cyan-600 dark:text-cyan-400">
                {{ ev.eventName }}
              </span>
              <span
                v-if="ev.userId"
                class="text-muted-foreground shrink-0 text-[11px] tabular-nums"
              >
                uid:{{ ev.userId }}
              </span>
            </div>
            <span class="text-muted-foreground shrink-0 text-[11px] tabular-nums">
              {{ formatTime(ev.eventTs) }}
            </span>
          </div>
          <div
            v-if="recentEvents.length === 0"
            class="text-muted-foreground py-8 text-center text-xs"
          >
            {{ $t('page.analytics.noData') }}
          </div>
        </div>
      </div>

      <!-- 风险告警流 -->
      <div
        class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm"
      >
        <div class="border-border/60 flex items-center justify-between border-b px-4 py-3">
          <span class="text-sm font-semibold text-rose-500 dark:text-rose-400">
            {{ $t('page.analytics.riskAlerts') }}
          </span>
          <span class="text-muted-foreground text-xs tabular-nums">
            {{ recentRisks.length }}
          </span>
        </div>
        <div class="max-h-72 space-y-2 overflow-y-auto p-3">
          <div
            v-for="(risk, idx) in recentRisks"
            :key="idx"
            class="flex items-center justify-between rounded-lg border-l-2 px-3 py-2 text-xs"
            :style="{
              borderLeftColor:
                riskLevelToColor[normalizeRiskLevel(risk.riskLevel)] ?? '#64748b',
              background: isHighOrCritical(risk.riskLevel)
                ? 'rgba(244, 63, 94, 0.08)'
                : undefined,
            }"
          >
            <div class="flex items-center gap-2 overflow-hidden">
              <span
                class="shrink-0 font-medium text-rose-600 dark:text-rose-400"
              >
                {{ risk.riskType }}
              </span>
              <span
                v-if="risk.ruleName"
                class="text-muted-foreground truncate text-[11px]"
              >
                {{ risk.ruleName }}
              </span>
            </div>
            <span class="text-muted-foreground shrink-0 text-[11px] tabular-nums">
              {{ formatRiskTime(risk.occurTime) }}
            </span>
          </div>
          <div
            v-if="recentRisks.length === 0"
            class="text-muted-foreground py-8 text-center text-xs"
          >
            {{ $t('page.analytics.noData') }}
          </div>
        </div>
      </div>

      <!-- 风险类型 TOP5 -->
      <div
        class="border-border/70 bg-card overflow-hidden rounded-xl border shadow-sm"
      >
        <div class="border-border/60 border-b px-4 py-3">
          <span class="text-foreground text-sm font-semibold">
            {{ $t('page.analytics.riskTypeTop') }}
          </span>
        </div>
        <div class="space-y-3.5 p-5">
          <div
            v-for="[type, cnt] in riskTypeTop"
            :key="type"
            class="flex items-center gap-3"
          >
            <span class="text-muted-foreground w-28 truncate text-xs font-medium">
              {{ type }}
            </span>
            <div class="bg-muted/60 h-2 flex-1 overflow-hidden rounded-full">
              <div
                class="h-2 rounded-full bg-rose-500 transition-all duration-300"
                :style="{
                  width: `${
                    riskTypeTop[0] && riskTypeTop[0][1] > 0
                      ? (cnt / riskTypeTop[0][1]) * 100
                      : 0
                  }%`,
                }"
              ></div>
            </div>
            <span
              class="text-foreground w-8 text-right text-xs font-semibold tabular-nums"
            >
              {{ cnt }}
            </span>
          </div>
          <div
            v-if="riskTypeTop.length === 0"
            class="text-muted-foreground py-8 text-center text-xs"
          >
            {{ $t('page.analytics.noData') }}
          </div>
        </div>
      </div>
    </div>
  </Page>
</template>
