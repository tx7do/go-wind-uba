<script lang="ts" setup>
import type {
  ubaservicev1_ActiveUsersResponse,
  ubaservicev1_EventTrendResponse,
  ubaservicev1_GroupByResponse,
} from '#/generated/api/admin/service/v1';

import { computed, onMounted, ref } from 'vue';
import { useRouter } from 'vue-router';

import {
  Activity,
  Compass,
  Filter,
  Layers,
  RefreshCw,
  Repeat,
  Sparkles,
  Users,
} from 'lucide-vue-next';

import { $t } from '#/locales';

import {
  fetchActiveUsers,
  fetchEventTrend,
  fetchGroupBy,
  lastDaysRange,
} from '#/api';

import AnalyticsChannelPie from './analytics-channel-pie.vue';
import AnalyticsPlatformPie from './analytics-platform-pie.vue';
import AnalyticsTrendBar from './analytics-trend-bar.vue';
import AnalyticsTrends from './analytics-trends.vue';
import AnalyticsVisits from './analytics-visits.vue';

defineOptions({ name: 'Analytics' });

const router = useRouter();

const rangeOptions = computed(() => [
  { label: $t('page.analytics.lastNRange', { days: 7 }), value: 7 },
  { label: $t('page.analytics.lastNRange', { days: 14 }), value: 14 },
  { label: $t('page.analytics.lastNRange', { days: 30 }), value: 30 },
]);
const selectedDays = ref<number>(7);
const activeTab = ref<'active' | 'trends'>('trends');
const loading = ref(false);

const activeResp = ref<ubaservicev1_ActiveUsersResponse>();
const trendResp = ref<ubaservicev1_EventTrendResponse>();
const topEventsResp = ref<ubaservicev1_GroupByResponse>();
const platformResp = ref<ubaservicev1_GroupByResponse>();
const channelResp = ref<ubaservicev1_GroupByResponse>();

const latestDau = computed(() => Number(activeResp.value?.latestDau ?? 0));
const latestMau = computed(() => Number(activeResp.value?.points?.at(-1)?.mau ?? 0));

const todayEvents = computed(() => {
  const points = trendResp.value?.points ?? [];
  if (points.length === 0) return 0;
  return Number(points[points.length - 1]?.value ?? 0);
});
const totalEvents = computed(() => Number(trendResp.value?.total ?? 0));

const platformTotal = computed(() => Math.round(Number(platformResp.value?.total ?? 0)));
const platformCount = computed(() => Number(platformResp.value?.buckets?.length ?? 0));

const channelTotal = computed(() => Math.round(Number(channelResp.value?.total ?? 0)));
const channelCount = computed(() => Number(channelResp.value?.buckets?.length ?? 0));

function formatNum(n: number): string {
  return new Intl.NumberFormat('zh-CN').format(n);
}

const kpiCards = computed(() => [
  {
    key: 'dau',
    title: $t('page.analytics.kpiDau'),
    value: formatNum(latestDau.value),
    subLabel: $t('page.analytics.kpiMauSub'),
    subValue: formatNum(latestMau.value),
    icon: Users,
    iconBg: 'bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400',
  },
  {
    key: 'events',
    title: $t('page.analytics.kpiEvents'),
    value: formatNum(totalEvents.value),
    subLabel: $t('page.analytics.kpiLatestBucket'),
    subValue: formatNum(todayEvents.value),
    icon: Activity,
    iconBg: 'bg-cyan-500/10 text-cyan-600 dark:bg-cyan-500/15 dark:text-cyan-400',
  },
  {
    key: 'platforms',
    title: $t('page.analytics.kpiPlatforms'),
    value: formatNum(platformCount.value),
    subLabel: $t('page.analytics.kpiUniqueUsers'),
    subValue: formatNum(platformTotal.value),
    icon: Layers,
    iconBg: 'bg-violet-500/10 text-violet-600 dark:bg-violet-500/15 dark:text-violet-400',
  },
  {
    key: 'channels',
    title: $t('page.analytics.kpiChannels'),
    value: formatNum(channelCount.value),
    subLabel: $t('page.analytics.kpiChannelEvents'),
    subValue: formatNum(channelTotal.value),
    icon: Compass,
    iconBg: 'bg-emerald-500/10 text-emerald-600 dark:bg-emerald-500/15 dark:text-emerald-400',
  },
]);

const quickLinks = computed(() => [
  { label: $t('page.analytics.quickFunnel'), path: '/data-analysis/funnel', icon: Filter },
  { label: $t('page.analytics.quickRetention'), path: '/data-analysis/retention', icon: Repeat },
  { label: $t('page.analytics.quickAiQuery'), path: '/ai/query', icon: Sparkles },
]);

async function loadDashboard() {
  loading.value = true;
  const range = lastDaysRange(selectedDays.value);
  try {
    await Promise.allSettled([
      fetchActiveUsers({ timeRange: range, granularity: 'DAY' })
        .then((resp) => {
          activeResp.value = resp;
        })
        .catch((error) => console.error('[dashboard] ActiveUsers failed:', error)),

      fetchEventTrend({
        queries: [],
        timeRange: range,
        granularity: 'DAY',
      })
        .then((resp) => {
          trendResp.value = resp;
        })
        .catch((error) => console.error('[dashboard] EventTrend failed:', error)),

      fetchGroupBy({
        timeRange: range,
        dimension: 'event_name',
        metric: 'COUNT',
        topN: 8,
      })
        .then((resp) => {
          topEventsResp.value = resp;
        })
        .catch((error) =>
          console.error('[dashboard] GroupBy(event_name) failed:', error),
        ),

      fetchGroupBy({
        timeRange: range,
        dimension: 'platform',
        metric: 'UNIQUE_USER',
        topN: 10,
      })
        .then((resp) => {
          platformResp.value = resp;
        })
        .catch((error) =>
          console.error('[dashboard] GroupBy(platform) failed:', error),
        ),

      fetchGroupBy({
        timeRange: range,
        dimension: 'channel',
        metric: 'COUNT',
        topN: 10,
      })
        .then((resp) => {
          channelResp.value = resp;
        })
        .catch((error) =>
          console.error('[dashboard] GroupBy(channel) failed:', error),
        ),
    ]);
  } finally {
    loading.value = false;
  }
}

function handleDaysChange(val: string | number) {
  selectedDays.value = Number(val);
  void loadDashboard();
}

onMounted(() => {
  void loadDashboard();
});
</script>

<template>
  <div class="space-y-4 p-5">
    <!-- 顶部控制栏：标题 + 快捷跳转 + 时间范围 + 刷新 -->
    <div
      class="flex flex-col gap-3 rounded-xl border border-border bg-card px-5 py-3.5 sm:flex-row sm:items-center sm:justify-between"
    >
      <div class="flex flex-wrap items-center gap-3">
        <div>
          <h1 class="text-foreground text-base font-semibold leading-tight">
            {{ $t('page.analytics.overviewTitle') }}
          </h1>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ $t('page.analytics.overviewSubtitle') }}
          </p>
        </div>
        <div class="hidden h-6 w-px bg-border sm:block"></div>
        <div class="flex flex-wrap items-center gap-1.5">
          <button
            v-for="item in quickLinks"
            :key="item.path"
            type="button"
            class="inline-flex cursor-pointer items-center gap-1.5 rounded-lg border border-border bg-transparent px-2.5 py-1 text-xs text-muted-foreground transition-colors hover:border-primary/40 hover:text-foreground"
            @click="router.push(item.path)"
          >
            <component :is="item.icon" class="size-3.5" />
            <span>{{ item.label }}</span>
          </button>
        </div>
      </div>

      <div class="flex items-center gap-2">
        <div
          class="inline-flex items-center rounded-lg border border-[#e5eaf2] bg-[#f1f5f9] p-[2px] dark:border-transparent dark:bg-[#0b1220]"
        >
          <button
            v-for="opt in rangeOptions"
            :key="opt.value"
            type="button"
            class="cursor-pointer rounded-md px-2.5 py-1 text-xs font-medium transition-colors"
            :class="
              selectedDays === opt.value
                ? 'border border-[#e2e8f0] bg-white text-[#0f172a] shadow-sm dark:border-white/10 dark:bg-[#1b2940] dark:text-[#f8fafc] dark:shadow-none'
                : 'border border-transparent text-[#64748b] hover:text-[#0f172a] dark:text-[#8b949e] dark:hover:text-[#e2e8f0]'
            "
            @click="handleDaysChange(opt.value)"
          >
            {{ opt.label }}
          </button>
        </div>
        <button
          type="button"
          :disabled="loading"
          class="inline-flex cursor-pointer items-center gap-1.5 rounded-lg border border-border bg-transparent px-3 py-1.5 text-xs font-medium text-foreground transition-colors hover:border-primary/40 hover:bg-accent disabled:opacity-60"
          @click="loadDashboard"
        >
          <RefreshCw class="size-3.5" :class="{ 'animate-spin': loading }" />
          <span>{{ $t('page.analytics.refresh') }}</span>
        </button>
      </div>
    </div>

    <!-- KPI 概览卡片（4 个独立指标，无重复命名） -->
    <div class="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
      <div
        v-for="card in kpiCards"
        :key="card.key"
        class="rounded-xl border border-border bg-card p-5 transition-colors hover:border-primary/30"
      >
        <div class="flex items-start justify-between">
          <span class="text-muted-foreground text-sm font-medium">
            {{ card.title }}
          </span>
          <span
            class="flex size-9 shrink-0 items-center justify-center rounded-lg"
            :class="card.iconBg"
          >
            <component :is="card.icon" class="size-4.5" />
          </span>
        </div>
        <div
          class="text-foreground mt-3 text-3xl font-bold tracking-tight tabular-nums"
        >
          {{ card.value }}
        </div>
        <div
          class="text-muted-foreground mt-3 flex items-center justify-between border-t border-border/60 pt-2.5 text-xs"
        >
          <span>{{ card.subLabel }}</span>
          <span class="text-foreground/85 font-medium tabular-nums">
            {{ card.subValue }}
          </span>
        </div>
      </div>
    </div>

    <!-- 主趋势图 -->
    <div class="rounded-xl border border-border bg-card p-5">
      <div class="mb-4 flex flex-wrap items-center justify-between gap-2">
        <div class="flex items-center gap-3">
          <div
            class="inline-flex items-center rounded-lg border border-[#e5eaf2] bg-[#f1f5f9] p-[2px] dark:border-transparent dark:bg-[#0b1220]"
          >
            <button
              type="button"
              class="cursor-pointer rounded-md px-3 py-1 text-xs font-medium transition-colors"
              :class="
                activeTab === 'trends'
                  ? 'border border-[#e2e8f0] bg-white text-[#0f172a] shadow-sm dark:border-white/10 dark:bg-[#1b2940] dark:text-[#f8fafc] dark:shadow-none'
                  : 'border border-transparent text-[#64748b] hover:text-[#0f172a] dark:text-[#8b949e] dark:hover:text-[#e2e8f0]'
              "
              @click="activeTab = 'trends'"
            >
              {{ $t('page.analytics.trendTabEvents') }}
            </button>
            <button
              type="button"
              class="cursor-pointer rounded-md px-3 py-1 text-xs font-medium transition-colors"
              :class="
                activeTab === 'active'
                  ? 'border border-[#e2e8f0] bg-white text-[#0f172a] shadow-sm dark:border-white/10 dark:bg-[#1b2940] dark:text-[#f8fafc] dark:shadow-none'
                  : 'border border-transparent text-[#64748b] hover:text-[#0f172a] dark:text-[#8b949e] dark:hover:text-[#e2e8f0]'
              "
              @click="activeTab = 'active'"
            >
              {{ $t('page.analytics.trendTabActive') }}
            </button>
          </div>
        </div>
        <span class="text-muted-foreground text-xs">
          {{ $t('page.analytics.statRangeLabel', { days: selectedDays }) }}
        </span>
      </div>
      <div class="h-[300px]">
        <AnalyticsTrends v-if="activeTab === 'trends'" :data="trendResp" />
        <AnalyticsVisits v-else :data="activeResp" />
      </div>
    </div>

    <!-- 底部三维洞察：Top 事件排行 / 平台分布 / 获客渠道 -->
    <div class="grid grid-cols-1 gap-4 lg:grid-cols-3">
      <div class="rounded-xl border border-border bg-card p-5">
        <div class="mb-3 flex items-center justify-between">
          <h2 class="text-foreground text-sm font-semibold">{{ $t('page.analytics.topEventsRanking') }}</h2>
          <span class="text-muted-foreground text-xs">{{ $t('page.analytics.byTriggerCount') }}</span>
        </div>
        <div class="h-[260px]">
          <AnalyticsTrendBar :data="topEventsResp" />
        </div>
      </div>

      <div class="rounded-xl border border-border bg-card p-5">
        <div class="mb-3 flex items-center justify-between">
          <h2 class="text-foreground text-sm font-semibold">{{ $t('page.analytics.platformDistribution') }}</h2>
          <span class="text-muted-foreground text-xs">{{ $t('page.analytics.byActiveUsers') }}</span>
        </div>
        <div class="h-[260px]">
          <AnalyticsPlatformPie :data="platformResp" />
        </div>
      </div>

      <div class="rounded-xl border border-border bg-card p-5">
        <div class="mb-3 flex items-center justify-between">
          <h2 class="text-foreground text-sm font-semibold">{{ $t('page.analytics.acquisitionChannels') }}</h2>
          <span class="text-muted-foreground text-xs">{{ $t('page.analytics.byEventCount') }}</span>
        </div>
        <div class="h-[260px]">
          <AnalyticsChannelPie :data="channelResp" />
        </div>
      </div>
    </div>
  </div>
</template>
