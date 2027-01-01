<script lang="ts" setup>
import type { ubaservicev1_DashboardWidget as DashboardWidgetType } from '#/generated/api/admin/service/v1';

import { computed, ref, watch } from 'vue';
import { useRoute, useRouter } from 'vue-router';

import { Page, useVbenDrawer } from '@vben/common-ui';
import {
  ArrowLeft,
  LayoutGrid,
  Maximize2,
  Minimize2,
  RefreshCw,
  Settings2,
} from 'lucide-vue-next';

import { useGetDashboard } from '#/api';
import { $t } from '#/locales';

import DashboardWidget from './dashboard-widget.vue';
import WidgetDrawer from './widget-drawer.vue';

const route = useRoute();
const router = useRouter();
const studioRef = ref<HTMLElement>();
const isFullscreen = ref(false);
const refreshing = ref(false);
const refreshKey = ref(0);

const dashboardId = computed(() => Number(route.params.id) || 0);

const req = computed(() => ({ id: dashboardId.value }));

const { data: dashboard, refetch } = useGetDashboard(
  req as any,
  {
    queryKey: ['getDashboardView', req],
    enabled: () => dashboardId.value > 0,
  } as any,
);

const widgets = computed(
  () => (dashboard.value?.widgets || []) as DashboardWidgetType[],
);

const title = computed(
  () => dashboard.value?.name || $t('page.dashboard.defaultViewTitle'),
);

watch(dashboardId, () => refetch());

const [WidgetDrawerPortal, widgetDrawerApi] = useVbenDrawer({
  connectedComponent: WidgetDrawer,
  onOpenChange(isOpen: boolean) {
    if (!isOpen) {
      refetch();
      refreshKey.value++;
    }
  },
});

function handleEditWidgets() {
  if (!dashboard.value) {
    return;
  }
  widgetDrawerApi.setData({
    dashboardId: dashboard.value.id,
    widgets: dashboard.value.widgets || [],
  });
  widgetDrawerApi.open();
}

async function handleRefresh() {
  refreshing.value = true;
  try {
    await refetch();
    refreshKey.value++;
  } finally {
    refreshing.value = false;
  }
}

async function toggleFullscreen() {
  if (!studioRef.value) return;
  if (document.fullscreenElement) {
    await document.exitFullscreen();
    isFullscreen.value = false;
  } else {
    await studioRef.value.requestFullscreen();
    isFullscreen.value = true;
  }
}
</script>

<template>
  <Page auto-content-height>
    <div ref="studioRef" class="uba-bi-studio">
      <!-- Studio 单行顶栏（对齐 go-wind-admin BI Studio 视觉规范） -->
      <header class="uba-bi-studio__topbar">
        <div class="uba-bi-studio__topbar-left">
          <button
            type="button"
            class="uba-bi-studio__icon-btn"
            :title="$t('page.dashboard.backToList')"
            @click="router.push('/custom-dashboards')"
          >
            <ArrowLeft class="size-4" />
          </button>
          <span class="uba-bi-studio__divider"></span>
          <LayoutGrid class="text-primary size-4 shrink-0" />
          <h1 class="uba-bi-studio__title truncate">{{ title }}</h1>
          <span class="uba-bi-studio__badge">
            {{ $t('page.dashboard.widgetCountBadge', { count: widgets.length }) }}
          </span>
        </div>

        <div class="uba-bi-studio__topbar-right">
          <button
            type="button"
            class="uba-bi-studio__btn"
            :disabled="refreshing"
            @click="handleRefresh"
          >
            <RefreshCw class="size-3.5" :class="{ 'animate-spin': refreshing }" />
            <span>{{ $t('page.dashboard.refresh') }}</span>
          </button>
          <button
            type="button"
            class="uba-bi-studio__icon-btn"
            :title="
              isFullscreen
                ? $t('page.dashboard.exitFullscreen')
                : $t('page.dashboard.fullscreen')
            "
            @click="toggleFullscreen"
          >
            <Minimize2 v-if="isFullscreen" class="size-4" />
            <Maximize2 v-else class="size-4" />
          </button>
          <span class="uba-bi-studio__divider"></span>
          <a-button type="primary" size="small" @click="handleEditWidgets">
            <template #icon>
              <Settings2 class="inline size-3.5" />
            </template>
            {{ $t('page.dashboard.widget.manage') }}
          </a-button>
        </div>
      </header>

      <!-- L0 凹槽点阵画布 + L1 浮起图表卡 -->
      <div class="uba-bi-studio__canvas">
        <a-row v-if="widgets.length > 0" :gutter="[16, 16]">
          <a-col
            v-for="widget in widgets"
            :key="`${widget.id}-${refreshKey}`"
            :md="24"
            :lg="Math.min(Math.max(widget.span || 12, 6), 24)"
            :xl="Math.min(Math.max(widget.span || 12, 6), 24)"
          >
            <div class="uba-bi-studio__widget-card">
              <DashboardWidget :app-id="dashboard?.appId" :widget="widget" />
            </div>
          </a-col>
        </a-row>

        <div v-else class="uba-bi-studio__empty">
          <div class="uba-bi-studio__empty-icon">
            <LayoutGrid class="text-primary size-6" />
          </div>
          <p class="text-foreground text-sm font-medium">
            {{ $t('page.dashboard.empty') }}
          </p>
          <a-button type="primary" class="mt-2" @click="handleEditWidgets">
            {{ $t('page.dashboard.widget.manage') }}
          </a-button>
        </div>
      </div>
    </div>
    <WidgetDrawerPortal />
  </Page>
</template>

<style scoped>
.uba-bi-studio {
  display: flex;
  flex-direction: column;
  height: 100%;
  min-height: 0;
  border-radius: 12px;
  border: 1px solid hsl(var(--border));
  overflow: hidden;
  background: hsl(var(--background-deep));
}

.uba-bi-studio:fullscreen {
  border-radius: 0;
  border: none;
}

.uba-bi-studio__topbar {
  height: 52px;
  flex-shrink: 0;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  padding: 0 16px;
  background: hsl(var(--card));
  border-bottom: 1px solid hsl(var(--border));
}

.uba-bi-studio__topbar-left,
.uba-bi-studio__topbar-right {
  display: flex;
  align-items: center;
  gap: 8px;
  min-width: 0;
}

.uba-bi-studio__divider {
  width: 1px;
  height: 18px;
  background: hsl(var(--border));
  flex-shrink: 0;
}

.uba-bi-studio__title {
  margin: 0;
  font-size: 14px;
  font-weight: 600;
  color: hsl(var(--foreground));
}

.uba-bi-studio__badge {
  font-size: 11px;
  line-height: 1;
  padding: 4px 8px;
  border-radius: 999px;
  color: hsl(var(--muted-foreground));
  background: hsl(var(--muted) / 0.6);
  white-space: nowrap;
}

.uba-bi-studio__btn,
.uba-bi-studio__icon-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 6px;
  height: 28px;
  padding: 0 10px;
  border-radius: 7px;
  font-size: 12px;
  font-weight: 500;
  cursor: pointer;
  color: hsl(var(--foreground));
  background: transparent;
  border: 1px solid hsl(var(--border));
  transition: all 0.15s ease;
}

.uba-bi-studio__icon-btn {
  width: 28px;
  padding: 0;
}

.uba-bi-studio__btn:hover,
.uba-bi-studio__icon-btn:hover {
  background: hsl(var(--accent));
  border-color: hsl(var(--primary) / 0.45);
}

.uba-bi-studio__btn:disabled {
  opacity: 0.45;
  cursor: not-allowed;
}

.uba-bi-studio__canvas {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  padding: 18px;
  background-color: hsl(var(--background-deep));
  background-image: radial-gradient(rgba(15, 23, 42, 0.08) 1px, transparent 1px);
  background-size: 20px 20px;
}

html.dark .uba-bi-studio__canvas {
  background-image: radial-gradient(rgba(148, 163, 184, 0.12) 1px, transparent 1px);
}

.uba-bi-studio__widget-card {
  border-radius: 12px;
  overflow: hidden;
  transition: transform 0.15s ease, box-shadow 0.15s ease;
}

.uba-bi-studio__widget-card:hover {
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.12);
}

.uba-bi-studio__empty {
  height: 100%;
  min-height: 320px;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 8px;
}

.uba-bi-studio__empty-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 52px;
  height: 52px;
  border-radius: 14px;
  border: 1px solid hsl(var(--primary) / 0.25);
  background: hsl(var(--primary) / 0.1);
}
</style>
