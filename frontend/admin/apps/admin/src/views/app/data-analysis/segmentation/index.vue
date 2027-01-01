<script lang="ts" setup>
import type {
  ubaservicev1_SegmentCondition,
  ubaservicev1_SegmentationResponse,
} from '#/generated/api/admin/service/v1';

import { computed, ref } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';
import { $t } from '@vben/locales';

import { notification } from 'ant-design-vue';

import { fetchSegmentation, lastDaysRange, useCreateSegment } from '#/api';
import { exportCsv } from '#/utils/csv-export';

import AnalyticsToolbar from '../components/analytics-toolbar.vue';
import { useEventOptions } from '../components/use-event-options';

const { eventOptions } = useEventOptions();

const range = ref(lastDaysRange(7));
const loading = ref(false);

const includeEvent = ref<string>('view_home');
const includeMinTimes = ref(1);
const excludeEvent = ref<string | undefined>(undefined);

const data = ref<ubaservicev1_SegmentationResponse>();

const { mutateAsync: createSegment } = useCreateSegment();

const rows = computed(() =>
  (data.value?.userIds ?? []).map((id, index) => ({
    index: index + 1,
    userId: String(id),
  })),
);
const hasData = computed(() => rows.value.length > 0);
const matchedTotal = computed(() => Number(data.value?.total ?? 0));

async function saveAsSegment() {
  if (!includeEvent.value) {
    notification.warning({
      message: $t('page.analytics.segmentSaveNeedEvent'),
    });
    return;
  }

  const name = `${$t('page.analytics.segmentAutoPrefix')}_${includeEvent.value}_${new Date().toISOString().slice(0, 10)}`;
  try {
    await createSegment({
      definition: {
        exclude: excludeEvent.value ? [{ eventName: excludeEvent.value }] : [],
        include: [
          {
            eventName: includeEvent.value,
            minTimes: includeMinTimes.value || 1,
          },
        ],
        limit: 50_000,
        timeRange: range.value,
      },
      enabled: true,
      name,
      refreshOnCreate: true,
    } as any);
    notification.success({
      message: $t('page.analytics.segmentSaved', { name }),
    });
  } catch {
    notification.error({ message: $t('page.analytics.segmentSaveFailed') });
  }
}

async function load() {
  if (!includeEvent.value) {
    data.value = undefined;
    return;
  }
  loading.value = true;
  try {
    const include: ubaservicev1_SegmentCondition[] = [
      { eventName: includeEvent.value, minTimes: includeMinTimes.value || 1 },
    ];
    const exclude: ubaservicev1_SegmentCondition[] = excludeEvent.value
      ? [{ eventName: excludeEvent.value }]
      : [];

    data.value = await fetchSegmentation({
      exclude,
      include,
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

function handleExport() {
  if (!hasData.value) return;
  exportCsv(
    'segmentation-users',
    ['userId'],
    rows.value.map((r) => [r.userId]),
  );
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
          <IconifyIcon class="size-5" icon="lucide:users" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('page.analytics.segmentation') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ $t('page.analytics.didEvent') }} {{ includeEvent || '—' }} ≥
            {{ includeMinTimes }} {{ $t('page.analytics.times') }}
            <template v-if="excludeEvent">
              · {{ $t('page.analytics.didNotEvent') }} {{ excludeEvent }}
            </template>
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
        <a-button type="primary" @click="saveAsSegment">
          <template #icon>
            <IconifyIcon class="size-3.5" icon="lucide:bookmark-plus" />
          </template>
          {{ $t('page.analytics.saveAsSegment') }}
        </a-button>
      </div>
    </div>

    <!-- 圈选条件构建器 -->
    <div
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center gap-3 rounded-xl border px-4 py-3 shadow-sm"
    >
      <div class="flex flex-wrap items-center gap-2">
        <span
          class="rounded bg-emerald-500/10 px-2 py-0.5 text-xs font-medium text-emerald-500"
        >
          {{ $t('page.analytics.didEvent') }}
        </span>
        <a-select
          v-model:value="includeEvent"
          :options="eventOptions"
          :placeholder="$t('page.analytics.eventName')"
          class="w-52"
          option-filter-prop="label"
          show-search
          size="small"
          @change="load"
        />
        <span class="text-muted-foreground text-xs">
          {{ $t('page.analytics.atLeast') }}
        </span>
        <a-input-number
          v-model:value="includeMinTimes"
          :min="1"
          class="w-20"
          size="small"
          @press-enter="load"
        />
        <span class="text-muted-foreground text-xs">
          {{ $t('page.analytics.times') }}
        </span>
      </div>

      <div class="bg-border/70 hidden h-5 w-px sm:block" />

      <div class="flex flex-wrap items-center gap-2">
        <span
          class="rounded bg-rose-500/10 px-2 py-0.5 text-xs font-medium text-rose-500"
        >
          {{ $t('page.analytics.didNotEvent') }}
        </span>
        <a-select
          v-model:value="excludeEvent"
          :options="eventOptions"
          :placeholder="$t('page.analytics.eventNameOptional')"
          allow-clear
          class="w-52"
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
            {{ $t('page.analytics.matchedUsers') }}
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
          {{ matchedTotal.toLocaleString() }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.didEvent') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:check-circle-2" />
          </span>
        </div>
        <div class="text-foreground mt-2 truncate text-lg font-semibold">
          {{ includeEvent || '—' }}
          <span class="text-muted-foreground ml-1 text-xs font-normal tabular-nums">
            ≥ {{ includeMinTimes }}
          </span>
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.analytics.didNotEvent') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-rose-500/10 text-rose-500 dark:bg-rose-500/15 dark:text-rose-400"
          >
            <IconifyIcon class="size-4" icon="lucide:ban" />
          </span>
        </div>
        <div class="text-foreground mt-2 truncate text-lg font-semibold">
          {{ excludeEvent || '—' }}
        </div>
      </div>
    </div>

    <!-- 用户列表 -->
    <div
      class="border-border/70 bg-card relative overflow-hidden rounded-xl border shadow-sm"
    >
      <a-spin
        v-if="loading"
        class="pointer-events-none absolute inset-0 z-10 flex items-center justify-center bg-white/60 dark:bg-[#0b0f19]/65"
      />
      <div
        class="border-border/60 flex items-center justify-between border-b px-4 py-3"
      >
        <span class="text-foreground text-sm font-semibold">
          {{ $t('page.analytics.segmentation') }}
        </span>
        <span class="text-muted-foreground text-xs tabular-nums">
          {{ rows.length }} / {{ matchedTotal }}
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
          :row-config="{ keyField: 'userId' }"
          border="inner"
          round
          show-overflow
          size="small"
        >
          <vxe-column
            :title="$t('page.analytics.index')"
            :width="72"
            align="center"
            field="index"
          />
          <vxe-column
            :min-width="200"
            :title="$t('page.analytics.userId')"
            field="userId"
          >
            <template #default="{ row }">
              <span class="font-mono text-xs font-medium">{{ row.userId }}</span>
            </template>
          </vxe-column>
        </vxe-table>
      </div>
    </div>
  </Page>
</template>
