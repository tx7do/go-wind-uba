<script lang="ts" setup>
import { nextTick, onBeforeUnmount, ref } from 'vue';

import { useVbenDrawer } from '@vben/common-ui';

import { $t } from '#/locales';
import { fetchReplaySessionEvents } from '#/api';

const sessionId = ref('');
const loading = ref(false);
const errorText = ref('');
const containerRef = ref<HTMLDivElement>();
const playerInstance = ref<any>(null);

async function load(sessionIdValue: string) {
  loading.value = true;
  errorText.value = '';
  destroyPlayer();
  try {
    const resp = await fetchReplaySessionEvents(sessionIdValue);
    let events: any[] = [];
    try {
      events = JSON.parse(resp.eventsJson || '[]');
    } catch {
      events = [];
    }

    if (!Array.isArray(events) || events.length < 2) {
      errorText.value = $t('page.analytics.noData');
      return;
    }

    // rrweb-player 动态导入（按需加载，构建器自动 code-split）
    const [{ default: RrwebPlayer }, cssModule] = await Promise.all([
      import('rrweb-player'),
      import('rrweb-player/dist/style.css'),
    ]);
    void cssModule;

    await nextTick();
    if (!containerRef.value) return;

    containerRef.value.innerHTML = '';
    const availableWidth = containerRef.value.clientWidth || 760;
    const width = Math.max(480, Math.min(760, availableWidth));
    const height = Math.round((width * 9) / 16);

    playerInstance.value = new RrwebPlayer({
      props: {
        autoPlay: false,
        events,
        height,
        showController: true,
        width,
      } as any,
      target: containerRef.value,
    });
  } catch (error) {
    errorText.value =
      error instanceof Error ? error.message : String(error ?? '');
  } finally {
    loading.value = false;
  }
}

function destroyPlayer() {
  const inst = playerInstance.value;
  if (inst) {
    try {
      if (typeof inst.pause === 'function') inst.pause();
    } catch {
      // ignore
    }
    try {
      if (typeof inst.$destroy === 'function') {
        inst.$destroy();
      } else if (typeof inst.destroy === 'function') {
        inst.destroy();
      }
    } catch {
      // ignore
    }
    playerInstance.value = null;
  }
  if (containerRef.value) {
    containerRef.value.innerHTML = '';
  }
}

const [Drawer, drawerApi] = useVbenDrawer({
  onOpenChange(isOpen) {
    if (isOpen) {
      const data = drawerApi.getData<Record<string, any>>();
      if (data?.sessionId) {
        sessionId.value = data.sessionId;
        void load(data.sessionId);
      }
    } else {
      destroyPlayer();
    }
  },
});

onBeforeUnmount(destroyPlayer);
</script>

<template>
  <Drawer
    :show-confirm-button="false"
    :title="$t('page.replay.playerTitle')"
    class="w-[820px]"
  >
    <a-spin :spinning="loading">
      <p v-if="sessionId" class="text-muted-foreground mb-3 text-xs">
        {{ $t('page.replay.sessionLabel') }}:
        <span class="font-mono">{{ sessionId }}</span>
      </p>
      <a-alert
        v-if="errorText"
        :message="errorText"
        class="mb-3"
        show-icon
        type="warning"
      />
      <div
        ref="containerRef"
        class="replay-player-host border-border/70 w-full overflow-hidden rounded-lg border bg-[#0b0f19]"
      />
    </a-spin>
  </Drawer>
</template>

<style scoped>
.replay-player-host :deep(.rr-player) {
  width: 100% !important;
  box-shadow: none;
  background: #0f172a;
}

.replay-player-host :deep(.rr-player__frame) {
  background: #0f172a;
}

.replay-player-host :deep(.rr-controller) {
  background: #111827;
  color: #e2e8f0;
  border-top: 1px solid #1e2a3f;
}

.replay-player-host :deep(.rr-timeline__time) {
  color: #cbd5e1;
}

.replay-player-host :deep(.rr-controller__btns button) {
  color: #cbd5e1;
}
</style>
