<script lang="ts" setup>
import type {
  ubaservicev1_IDMapping,
  ubaservicev1_UserTag as UserTag,
} from '#/generated/api/admin/service/v1';

import { computed, onMounted, reactive, ref } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';

import {
  message,
  TabPane,
  Tabs,
  Tag,
  Timeline,
  TimelineItem,
} from 'ant-design-vue';

import {
  fetchListApplications,
  fetchListIDMappings,
  fetchListSessions,
  fetchListUserTags,
  PaginationQuery,
  useBehaviorSequence,
} from '#/api';
import { $t } from '#/locales';

const userIdText = ref<string>('1001');
const appId = ref<number>();
const userCandidates = ref<{ label: string; value: string }[]>([]);
const appOptions = ref<{ label: string; value: number }[]>([]);
const activeTab = ref('sequence');

// 行为序列：用户 ID 就绪后自动查询
const sequenceReq = reactive<Record<string, any>>({
  appId: undefined,
  limit: 100,
  timeRange: {
    endMs: Date.now(),
    startMs: Date.now() - 30 * 86_400_000,
  },
  userId: 0,
});

const { data: sequence, isFetching: sequenceLoading } = useBehaviorSequence(
  sequenceReq as any,
  {
    enabled: () => sequenceReq.userId > 0,
    queryKey: ['userBehaviorSequence', sequenceReq],
  } as any,
);

const tags = ref<UserTag[]>([]);
const idMappings = ref<ubaservicev1_IDMapping[]>([]);
const extraLoading = ref(false);

const events = computed(() => sequence.value?.events ?? []);

const filteredUserOptions = computed(() => {
  const q = userIdText.value.trim().toLowerCase();
  if (!q) return userCandidates.value;
  return userCandidates.value.filter(
    (o) =>
      o.value.toLowerCase().includes(q) || o.label.toLowerCase().includes(q),
  );
});

async function loadCandidates() {
  const [sessRes, appRes] = await Promise.allSettled([
    fetchListSessions({
      page: 1,
      pageSize: 50,
    } as any),
    fetchListApplications(
      new PaginationQuery({ paging: { page: 1, pageSize: 100 } }),
    ),
  ]);

  if (sessRes.status === 'fulfilled') {
    const seen = new Map<string, number>();
    for (const s of (sessRes.value as any)?.items ?? []) {
      const uid = String(s.userId ?? '').trim();
      if (!uid || uid === '0') continue;
      seen.set(uid, (seen.get(uid) ?? 0) + 1);
    }
    userCandidates.value = [...seen.entries()]
      .sort((a, b) => b[1] - a[1])
      .slice(0, 50)
      .map(([uid, cnt]) => ({
        label: `${uid} · ${cnt} sessions`,
        value: uid,
      }));
  }

  if (appRes.status === 'fulfilled') {
    appOptions.value = (appRes.value?.items ?? [])
      .filter((a: any) => a.id !== undefined)
      .map((a: any) => ({
        label: a.name ? `${a.name} (#${a.id})` : `#${a.id}`,
        value: Number(a.id),
      }));
  }
}

async function handleSearch() {
  const uid = Number(userIdText.value.trim());
  if (!uid || uid <= 0 || Number.isNaN(uid)) {
    message.warning($t('page.userProfile.userIdPlaceholder'));
    return;
  }

  sequenceReq.userId = uid;
  sequenceReq.appId = appId.value && appId.value > 0 ? appId.value : undefined;
  sequenceReq.timeRange = {
    endMs: Date.now(),
    startMs: Date.now() - 30 * 86_400_000,
  };

  extraLoading.value = true;
  try {
    const [tagResp, mappingResp] = await Promise.allSettled([
      fetchListUserTags(
        new PaginationQuery({
          formValues: { user_id: uid },
          paging: { page: 1, pageSize: 100 },
        }),
      ),
      fetchListIDMappings(
        new PaginationQuery({
          formValues: { id_value: String(uid) },
          paging: { page: 1, pageSize: 100 },
        }),
      ),
    ]);

    if (tagResp.status === 'fulfilled') {
      tags.value = (tagResp.value.items || []) as UserTag[];
    }
    if (mappingResp.status === 'fulfilled') {
      idMappings.value = (mappingResp.value.items ||
        []) as ubaservicev1_IDMapping[];
    }
  } finally {
    extraLoading.value = false;
  }
}

function fmtTime(ts?: Date | number | string) {
  if (!ts) return '-';
  const d = typeof ts === 'object' ? (ts as Date) : new Date(Number(ts));
  if (Number.isNaN(d.getTime())) return String(ts);
  return d.toLocaleString();
}

onMounted(async () => {
  await loadCandidates();
  if (
    !userCandidates.value.some((o) => o.value === userIdText.value) &&
    userCandidates.value.length > 0
  ) {
    userIdText.value = userCandidates.value[0]!.value;
  }
  await handleSearch();
});
</script>

<template>
  <Page auto-content-height>
    <!-- 顶部标题栏 -->
    <div class="mb-4 flex flex-wrap items-center justify-between gap-3">
      <div class="flex items-center gap-3">
        <div
          class="bg-primary/10 text-primary flex size-9 items-center justify-center rounded-lg"
        >
          <IconifyIcon class="size-5" icon="lucide:user-round-search" />
        </div>
        <div>
          <h3 class="text-foreground text-base leading-tight font-semibold">
            {{ $t('menu.userProfile.moduleName') }}
          </h3>
          <p class="text-muted-foreground mt-0.5 text-xs">
            {{ $t('page.userProfile.tab.sequence') }} ·
            {{ $t('page.userProfile.tab.tags') }} ·
            {{ $t('page.userProfile.tab.ids') }}
          </p>
        </div>
      </div>
    </div>

    <!-- 查询栏 -->
    <div
      class="border-border/70 bg-card mb-4 flex flex-wrap items-center gap-3 rounded-xl border px-4 py-3 shadow-sm"
    >
      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.userProfile.userId') }}
        </span>
        <a-auto-complete
          v-model:value="userIdText"
          :options="filteredUserOptions"
          class="w-56"
          size="small"
          @select="handleSearch"
        >
          <a-input
            :placeholder="$t('page.userProfile.userIdPlaceholder')"
            allow-clear
            @press-enter="handleSearch"
          />
        </a-auto-complete>
      </div>

      <div class="flex items-center gap-2">
        <span class="text-muted-foreground text-xs font-medium">
          {{ $t('page.userProfile.appId') }}
        </span>
        <a-select
          v-model:value="appId"
          :options="appOptions"
          :placeholder="$t('page.userProfile.appIdOptional')"
          allow-clear
          class="w-48"
          option-filter-prop="label"
          show-search
          size="small"
        />
      </div>

      <a-button
        :loading="sequenceLoading || extraLoading"
        size="small"
        type="primary"
        @click="handleSearch"
      >
        <template #icon>
          <IconifyIcon class="size-3.5" icon="lucide:search" />
        </template>
        {{ $t('page.userProfile.search') }}
      </a-button>
    </div>

    <!-- 3 KPI 卡片 -->
    <div
      v-if="sequenceReq.userId > 0"
      class="mb-4 grid grid-cols-1 gap-3.5 sm:grid-cols-3"
    >
      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.userProfile.tab.sequence') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-blue-500/10 text-blue-500 dark:bg-blue-500/15 dark:text-blue-400"
          >
            <IconifyIcon class="size-4" icon="lucide:activity" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ events.length }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.userProfile.tab.tags') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-emerald-500/10 text-emerald-500 dark:bg-emerald-500/15 dark:text-emerald-400"
          >
            <IconifyIcon class="size-4" icon="lucide:tags" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ tags.length }}
        </div>
      </div>

      <div class="border-border/70 bg-card rounded-xl border p-4 shadow-sm">
        <div class="flex items-center justify-between">
          <span class="text-muted-foreground text-xs font-medium">
            {{ $t('page.userProfile.tab.ids') }}
          </span>
          <span
            class="flex size-8 items-center justify-center rounded-lg bg-violet-500/10 text-violet-500 dark:bg-violet-500/15 dark:text-violet-400"
          >
            <IconifyIcon class="size-4" icon="lucide:fingerprint" />
          </span>
        </div>
        <div class="text-foreground mt-2 text-2xl font-semibold tabular-nums">
          {{ idMappings.length }}
        </div>
      </div>
    </div>

    <!-- 内容区 Tabs -->
    <div
      v-if="sequenceReq.userId > 0"
      class="border-border/70 bg-card overflow-hidden rounded-xl border px-4 py-2 shadow-sm"
    >
      <Tabs v-model:active-key="activeTab">
        <TabPane
          key="sequence"
          :tab="`${$t('page.userProfile.tab.sequence')} (${events.length})`"
        >
          <a-spin :spinning="sequenceLoading">
            <Timeline v-if="events.length > 0" class="mt-3 px-2">
              <TimelineItem v-for="(event, index) in events" :key="index">
                <div class="flex flex-wrap items-center gap-3">
                  <span
                    class="text-muted-foreground w-40 shrink-0 text-xs tabular-nums"
                  >
                    {{ fmtTime(event.timestamp) }}
                  </span>
                  <Tag class="m-0" color="blue">{{ event.eventName }}</Tag>
                  <span
                    v-if="event.referer"
                    class="text-muted-foreground truncate text-xs"
                  >
                    {{ event.referer }}
                  </span>
                </div>
              </TimelineItem>
            </Timeline>
            <div v-else class="py-10">
              <a-empty :description="$t('page.userProfile.noEvents')" />
            </div>
          </a-spin>
        </TabPane>

        <TabPane
          key="tags"
          :tab="`${$t('page.userProfile.tab.tags')} (${tags.length})`"
        >
          <div class="pb-3">
            <vxe-table
              :column-config="{ resizable: true }"
              :data="tags"
              :row-config="{ keyField: 'id' }"
              border="inner"
              round
              show-overflow
              size="small"
            >
              <vxe-column
                :title="$t('page.userProfile.tag.tagKey')"
                :width="160"
                field="tagId"
              />
              <vxe-column
                :title="$t('page.userProfile.tag.tagValue')"
                :min-width="180"
                field="valueLabel"
              />
              <vxe-column
                :title="$t('page.userProfile.tag.source')"
                :width="120"
                field="source"
              >
                <template #default="{ row }">
                  <Tag>{{ row.source || '-' }}</Tag>
                </template>
              </vxe-column>
              <vxe-column
                :title="$t('page.userProfile.tag.confidence')"
                :width="100"
                field="confidence"
              />
              <vxe-column
                :title="$t('page.userProfile.tag.effectiveTime')"
                :width="170"
                field="effectiveTime"
              >
                <template #default="{ row }">
                  {{ fmtTime(row.effectiveTime) }}
                </template>
              </vxe-column>
            </vxe-table>
          </div>
        </TabPane>

        <TabPane
          key="ids"
          :tab="`${$t('page.userProfile.tab.ids')} (${idMappings.length})`"
        >
          <div class="pb-3">
            <vxe-table
              :column-config="{ resizable: true }"
              :data="idMappings"
              :row-config="{ keyField: 'id' }"
              border="inner"
              round
              show-overflow
              size="small"
            >
              <vxe-column
                :title="$t('page.userProfile.id.idType')"
                :width="120"
                field="idType"
              />
              <vxe-column
                :title="$t('page.userProfile.id.idValue')"
                :min-width="220"
                field="idValue"
              />
              <vxe-column
                :title="$t('page.userProfile.id.globalUserId')"
                :width="200"
                field="globalUserId"
              />
              <vxe-column
                :title="$t('page.userProfile.id.confidence')"
                :width="100"
                field="confidence"
              />
              <vxe-column
                :title="$t('page.userProfile.id.firstSeen')"
                :width="170"
                field="firstSeen"
              >
                <template #default="{ row }">
                  {{ fmtTime(row.firstSeen) }}
                </template>
              </vxe-column>
            </vxe-table>
          </div>
        </TabPane>
      </Tabs>
    </div>

    <div
      v-else
      class="border-border/70 bg-card rounded-xl border py-12 shadow-sm"
    >
      <a-empty :description="$t('page.userProfile.empty')" />
    </div>
  </Page>
</template>
