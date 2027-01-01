<script lang="ts" setup>
import type { ubaservicev1_OnlineStatsResponse } from '#/generated/api/admin/service/v1';

import { ref } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import { $t } from '@vben/locales';

import { fetchOnlineStats, lastDaysRange } from '#/api';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';

const range = ref(lastDaysRange(1));
const loading = ref(false);
const serverId = ref('');

const data = ref<ubaservicev1_OnlineStatsResponse>();

async function load() {
  loading.value = true;
  try {
    data.value = await fetchOnlineStats({
      serverId: serverId.value.trim() || undefined,
      timeRange: range.value,
    });
  } catch {
    data.value = undefined;
  } finally {
    loading.value = false;
  }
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
          <IconifyIcon class="size-5" icon="lucide:radio" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.onlineStats') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ serverId || $t('page.analytics.allEvents') }}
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
      </div>
    </div>

    <!-- 参数栏 -->
    <div
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center gap-3 rounded-xl border px-4 py-3 shadow-sm"
    >
      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.analytics.serverId') }}
        </span>
        <a-input
          v-model:value="serverId"
          :placeholder="$t('page.analytics.serverIdOptional')"
          allow-clear
          class="w-44"
          size="small"
          @press-enter="load"
        />
      </div>
      <a-button :loading="loading" size="small" type="primary" @click="load">
        <template #icon>
          <IconifyIcon class="size-3.5" icon="lucide:play" />
        </template>
        {{ $t('page.analytics.runAnalysis') }}
      </a-button>
    </div>

    <!-- 4 张 KPI 卡片 -->
    <div class="relative mb-4 grid grid-cols-2 gap-3.5 md:grid-cols-4">
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center rounded-xl bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.pcu') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:flame" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ Number(data?.pcu ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.acu') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-cyan-500/10 text-cyan-500 dark:bg-cyan-500/15 dark:text-cyan-400"
          >
            <IconifyIcon class="size-4" icon="lucide:users" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ Number(data?.acu ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.totalSessions') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:layers" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ Number(data?.totalSessions ?? 0).toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.durationMinutes') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-violet-500/10 text-violet-500 dark:bg-violet-500/15 dark:text-violet-400"
          >
            <IconifyIcon class="size-4" icon="lucide:clock" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ Number(data?.durationMinutes ?? 0).toLocaleString() }}
          <span class="text-muted-foreground ml-1 text-sm font-normal">min</span>
        </div>
      </div>
    </div>

    <!-- 口径说明条（适配暗色冷海蓝主题） -->
    <div
      class="flex items-start gap-2.5 rounded-xl border border-amber-500/25 bg-amber-500/10 px-4 py-3 text-xs leading-relaxed text-amber-700 dark:border-amber-400/20 dark:bg-amber-400/10 dark:text-amber-300"
    >
      <IconifyIcon class="mt-0.5 size-4 shrink-0" icon="lucide:info" />
      <span>{{ $t('page.analytics.pcuNote') }}</span>
    </div>
  </Page>
</template>
