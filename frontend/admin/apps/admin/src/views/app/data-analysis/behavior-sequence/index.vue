<script lang="ts" setup>
import type { ubaservicev1_BehaviorSequenceResponse } from '#/generated/api/admin/service/v1';

import { computed, onMounted, ref } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';

import dayjs from 'dayjs';

import { fetchBehaviorSequence, fetchListSessions, lastDaysRange } from '#/api';
import { $t } from '#/locales';
import { PaginationQuery } from '#/transport/rest';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';
import { useEventOptions } from '../components/use-event-options';

const { eventOptions } = useEventOptions();

const range = ref(lastDaysRange(7));
const loading = ref(false);
const viewMode = ref<'table' | 'timeline'>('timeline');

const userIdInput = ref<string>('1001');
const userIdOptions = ref<{ label: string; value: string }[]>([]);
const eventName = ref<string | undefined>(undefined);

const data = ref<ubaservicev1_BehaviorSequenceResponse>();

async function loadRecentUserIds() {
  try {
    const resp = await fetchListSessions(
      new PaginationQuery({ paging: { page: 1, pageSize: 50 } }),
    );
    const seen = new Set<string>();
    const opts: { label: string; value: string }[] = [];
    for (const s of resp?.items ?? []) {
      const uid = String(s.userId ?? '').trim();
      if (!uid || uid === '0' || seen.has(uid)) continue;
      seen.add(uid);
      const meta = s.platform ? ` · ${s.platform}` : '';
      opts.push({ label: `${uid}${meta}`, value: uid });
    }
    userIdOptions.value = opts;
    if (opts.length > 0 && !seen.has(userIdInput.value)) {
      userIdInput.value = opts[0]!.value;
    }
  } catch {
    // 静默降级，仍支持手动输入任意 user_id
  }
}

onMounted(() => {
  void loadRecentUserIds();
});

const events = computed(() =>
  (data.value?.events ?? []).map((ev, idx) => ({
    channel: ev.channel || '-',
    eventName: ev.eventName || '-',
    idx: idx + 1,
    platform: ev.platform || '-',
    referer: ev.referer || '-',
    sessionId: ev.sessionId || '-',
    timeLabel: ev.timestamp
      ? dayjs(Number(ev.timestamp)).format('YYYY-MM-DD HH:mm:ss')
      : '-',
    timestamp: Number(ev.timestamp ?? 0),
  })),
);

const hasData = computed(() => events.value.length > 0);
const uniqueSessions = computed(
  () =>
    new Set(
      events.value.map((e) => e.sessionId).filter((s) => s && s !== '-'),
    ).size,
);
const uniqueEventTypes = computed(
  () => new Set(events.value.map((e) => e.eventName)).size,
);

const EVENT_COLORS: Record<string, string> = {
  add_to_cart: '#06b6d4',
  app_launch: '#3b82f6',
  click: '#8b5cf6',
  pay_success: '#10b981',
  search: '#f59e0b',
  share: '#ec4899',
  submit_order: '#14b8a6',
  view_home: '#2563eb',
  view_product: '#6366f1',
};

function eventColor(name: string): string {
  return EVENT_COLORS[name] ?? '#64748b';
}

async function load() {
  const uid = Number((userIdInput.value || '').trim());
  if (!uid || Number.isNaN(uid)) return;
  loading.value = true;
  try {
    data.value = await fetchBehaviorSequence({
      eventName: eventName.value || undefined,
      timeRange: range.value,
      userId: uid,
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
    `behavior-sequence-u${userIdInput.value}`,
    ['time', 'eventName', 'sessionId', 'platform', 'channel', 'referer'],
    events.value.map((e) => [
      e.timeLabel,
      e.eventName,
      e.sessionId,
      e.platform,
      e.channel,
      e.referer,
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
          <IconifyIcon class="size-5" icon="lucide:git-commit-horizontal" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.behaviorSequence') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs tabular-nums">
            {{ $t('page.analytics.userId') }} #{{ userIdInput }}
            <template v-if="eventName"> · {{ eventName }}</template>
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
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center justify-between gap-3 rounded-xl border px-4 py-3 shadow-sm"
    >
      <div class="flex flex-wrap items-center gap-3">
        <div class="flex items-center gap-2">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.userId') }}
          </span>
          <a-auto-complete
            v-model:value="userIdInput"
            :options="userIdOptions"
            class="w-40"
            filter-option
            size="small"
            @select="load"
          >
            <a-input
              :placeholder="$t('page.analytics.userId')"
              allow-clear
              size="small"
              @press-enter="load"
            />
          </a-auto-complete>
        </div>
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

      <div
        class="border-border/70 bg-muted/40 inline-flex shrink-0 items-center rounded-lg border p-0.5"
      >
        <button
          :class="
            viewMode === 'timeline'
              ? 'bg-primary text-primary-foreground shadow-sm'
              : 'text-muted-foreground hover:text-foreground'
          "
          class="inline-flex cursor-pointer items-center gap-1.5 rounded-md px-2.5 py-1 text-xs font-medium transition-all"
          type="button"
          @click="viewMode = 'timeline'"
        >
          <IconifyIcon class="size-3.5" icon="lucide:git-commit-vertical" />
          <span>{{ $t('page.analytics.behaviorSequence') }}</span>
        </button>
        <button
          :class="
            viewMode === 'table'
              ? 'bg-primary text-primary-foreground shadow-sm'
              : 'text-muted-foreground hover:text-foreground'
          "
          class="inline-flex cursor-pointer items-center gap-1.5 rounded-md px-2.5 py-1 text-xs font-medium transition-all"
          type="button"
          @click="viewMode = 'table'"
        >
          <IconifyIcon class="size-3.5" icon="lucide:table-2" />
          <span>{{ $t('page.analytics.tableView') }}</span>
        </button>
      </div>
    </div>

    <!-- 3 KPI 卡片 -->
    <div class="mb-4 grid grid-cols-1 gap-3.5 sm:grid-cols-3">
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
          {{ events.length.toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.sessionCount') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:layers" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ uniqueSessions }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.eventName') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:tags" />
          </span>
        </div>
        <div
          class="text-foreground mt-2 text-2xl font-semibold tracking-tight tabular-nums"
        >
          {{ uniqueEventTypes }}
        </div>
      </div>
    </div>

    <!-- 序列内容卡片 -->
    <div
      class="border-border/70 bg-card relative overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/60 border-b px-4 py-3">
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.behaviorSequence') }}
        </span>
      </div>

      <div class="p-4">
        <div
          v-if="!loading && !hasData"
          class="flex h-[260px] items-center justify-center"
        >
          <a-empty :description="$t('page.analytics.noData')" />
        </div>

        <!-- 时间线视图 -->
        <div
          v-else-if="viewMode === 'timeline'"
          class="relative space-y-2.5 pl-1"
        >
          <div
            v-if="events.length > 1"
            class="border-border/70 pointer-events-none absolute top-4 bottom-4 left-[15px] border-l"
          />
          <div
            v-for="ev in events"
            :key="`${ev.timestamp}-${ev.idx}`"
            class="border-border/50 bg-muted/15 hover:border-primary/35 hover:bg-muted/30 relative flex flex-wrap items-center gap-3 rounded-lg border px-3 py-2.5 transition-colors"
          >
            <span
              :style="{ backgroundColor: eventColor(ev.eventName) }"
              class="ring-card relative z-10 size-3 shrink-0 rounded-full ring-4"
            />
            <span
              class="text-muted-foreground w-36 shrink-0 font-mono text-xs tabular-nums"
            >
              {{ ev.timeLabel }}
            </span>
            <span
              :style="{
                backgroundColor: `${eventColor(ev.eventName)}1f`,
                color: eventColor(ev.eventName),
              }"
              class="rounded-md px-2 py-0.5 text-xs font-semibold"
            >
              {{ ev.eventName }}
            </span>
            <div class="ml-auto flex flex-wrap items-center gap-2 text-[11px]">
              <span
                v-if="ev.platform !== '-'"
                class="bg-muted/60 text-muted-foreground rounded px-1.5 py-0.5"
              >
                {{ ev.platform }}
              </span>
              <span
                v-if="ev.channel !== '-'"
                class="bg-muted/60 text-muted-foreground rounded px-1.5 py-0.5"
              >
                {{ ev.channel }}
              </span>
              <span
                v-if="ev.sessionId !== '-'"
                class="text-muted-foreground font-mono"
              >
                {{ ev.sessionId }}
              </span>
            </div>
          </div>
        </div>

        <!-- 表格视图 -->
        <vxe-table
          v-else
          :column-config="{ resizable: true }"
          :data="events"
          :max-height="460"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column
            :title="$t('page.analytics.index')"
            :width="60"
            align="center"
            field="idx"
          />
          <vxe-column
            :title="$t('page.analytics.eventTime')"
            :width="170"
            field="timeLabel"
          />
          <vxe-column
            :min-width="140"
            :title="$t('page.analytics.eventName')"
            field="eventName"
          >
            <template #default="{ row }">
              <span
                :style="{
                  backgroundColor: `${eventColor(row.eventName)}1f`,
                  color: eventColor(row.eventName),
                }"
                class="rounded px-2 py-0.5 text-xs font-medium"
              >
                {{ row.eventName }}
              </span>
            </template>
          </vxe-column>
          <vxe-column
            :title="$t('page.analytics.sessionId')"
            :width="150"
            field="sessionId"
          />
          <vxe-column
            :title="$t('page.analytics.platform')"
            :width="100"
            field="platform"
          />
          <vxe-column
            :title="$t('page.analytics.channel')"
            :width="100"
            field="channel"
          />
          <vxe-column
            :min-width="140"
            :title="$t('page.analytics.referer')"
            field="referer"
          />
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
