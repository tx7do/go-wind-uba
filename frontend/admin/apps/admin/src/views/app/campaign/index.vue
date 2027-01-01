<script lang="ts" setup>
import type { VxeGridListeners, VxeGridProps } from '#/adapter/vxe-table';
import type { ubaservicev1_Campaign as Campaign } from '#/generated/api/admin/service/v1';

import { h, onMounted, ref } from 'vue';

import { Page, useVbenDrawer } from '@vben/common-ui';
import {
  LucideFilePenLine,
  LucideRocket,
  LucideSend,
  LucideTrash2,
} from '@vben/icons';

import { notification } from 'ant-design-vue';

import { useVbenVxeGrid } from '#/adapter/vxe-table';
import { $t } from '#/locales';
import {
  fetchListCampaigns,
  fetchListSegments,
  PaginationQuery,
  useCancelCampaign,
  useDeleteCampaign,
  useSendCampaign,
} from '#/api';
import CampaignDrawer from './campaign-drawer.vue';

const { mutateAsync: deleteCampaign } = useDeleteCampaign();
const { mutateAsync: sendCampaign } = useSendCampaign();
const { mutateAsync: cancelCampaign } = useCancelCampaign();

const segmentNameMap = ref<Record<string, string>>({});

async function loadSegmentMap() {
  try {
    const resp = await fetchListSegments(
      new PaginationQuery({ paging: { page: 1, pageSize: 200 } }),
    );
    const map: Record<string, string> = {};
    for (const seg of resp.items || []) {
      if (seg.id !== undefined && seg.name) {
        map[String(seg.id)] = seg.name;
      }
    }
    segmentNameMap.value = map;
  } catch {
    // 静默降级显示 ID
  }
}

onMounted(() => {
  void loadSegmentMap();
});

function normalizeStatus(status?: string): string {
  if (!status) return '';
  return status.replace(/^CAMPAIGN_STATUS_/, '');
}

const statusColor: Record<string, string> = {
  DRAFT: 'default',
  SCHEDULED: 'processing',
  SENDING: 'processing',
  SENT: 'success',
  PARTIAL: 'warning',
  FAILED: 'error',
  CANCELLED: 'default',
};

const statusText: Record<string, string> = {
  DRAFT: 'page.campaign.status.draft',
  SCHEDULED: 'page.campaign.status.scheduled',
  SENDING: 'page.campaign.status.sending',
  SENT: 'page.campaign.status.sent',
  PARTIAL: 'page.campaign.status.partial',
  FAILED: 'page.campaign.status.failed',
  CANCELLED: 'page.campaign.status.cancelled',
};

const formOptions = {
  collapsed: false,
  showCollapseButton: false,
  submitOnEnter: true,
  schema: [
    {
      component: 'Input',
      fieldName: 'name',
      label: $t('page.campaign.name'),
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Input',
      fieldName: 'title',
      label: $t('page.campaign.title'),
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'status',
      label: $t('page.campaign.statusLabel'),
      componentProps: {
        allowClear: true,
        options: Object.entries(statusText).map(([value, key]) => ({
          label: $t(key),
          value,
        })),
        placeholder: $t('ui.placeholder.select'),
      },
    },
  ],
};

const gridOptions: VxeGridProps<Campaign> = {
  height: 'auto',
  stripe: true,
  autoResize: true,
  toolbarConfig: {
    custom: true,
    refresh: true,
    zoom: true,
  },
  pagerConfig: {},
  rowConfig: {
    isHover: true,
    resizable: true,
  },
  tooltipConfig: {
    showAll: true,
    enterable: true,
  },
  proxyConfig: {
    ajax: {
      query: async ({ page }, formValues) => {
        return await fetchListCampaigns(
          new PaginationQuery({
            paging: { page: page.currentPage, pageSize: page.pageSize },
            formValues,
          }),
        );
      },
    },
  },
  columns: [
    {
      title: $t('page.campaign.name'),
      field: 'name',
      minWidth: 160,
      fixed: 'left',
      align: 'left',
    },
    {
      title: $t('page.campaign.segmentId'),
      field: 'segmentId',
      minWidth: 150,
      align: 'left',
      formatter: ({ cellValue }) =>
        cellValue !== undefined && cellValue !== null
          ? segmentNameMap.value[String(cellValue)] || String(cellValue)
          : '-',
    },
    {
      title: $t('page.campaign.title'),
      field: 'title',
      minWidth: 180,
      align: 'left',
    },
    {
      title: $t('page.campaign.statusLabel'),
      field: 'status',
      minWidth: 110,
      slots: { default: 'status' },
    },
    {
      title: $t('page.campaign.progress'),
      field: 'totalCount',
      minWidth: 180,
      formatter: ({ row }) =>
        `${row.sentCount ?? 0}/${row.totalCount ?? 0}${
          (row.failedCount ?? 0) > 0
            ? $t('page.campaign.failedSuffix', { count: row.failedCount })
            : ''
        }`,
    },
    {
      title: $t('page.campaign.scheduledAt'),
      field: 'scheduledAt',
      formatter: 'formatDateTime',
      minWidth: 160,
    },
    {
      title: $t('page.campaign.lastSentAt'),
      field: 'lastSentAt',
      formatter: 'formatDateTime',
      minWidth: 160,
    },
    {
      title: $t('ui.table.createdAt'),
      field: 'createdAt',
      formatter: 'formatDateTime',
      minWidth: 160,
    },
    {
      title: $t('ui.table.action'),
      field: 'action',
      fixed: 'right',
      slots: { default: 'action' },
      minWidth: 270,
    },
  ],
};

const gridEvents: VxeGridListeners<Campaign> = {};

const [Grid, gridApi] = useVbenVxeGrid({
  gridOptions,
  formOptions,
  gridEvents,
});

const [Drawer, drawerApi] = useVbenDrawer({
  connectedComponent: CampaignDrawer,
  onOpenChange(isOpen: boolean) {
    if (!isOpen) {
      gridApi.reload();
    }
  },
});

function openDrawer(create: boolean, row?: any) {
  drawerApi.setData({ create, row });
  drawerApi.open();
}

function handleCreate() {
  openDrawer(true);
}

function handleEdit(row: any) {
  openDrawer(false, row);
}

async function handleSend(row: any) {
  try {
    await sendCampaign(row.id);
    notification.success({
      message: $t('page.campaign.sendSuccess'),
    });
  } catch {
    notification.error({
      message: $t('page.campaign.sendFailed'),
    });
  } finally {
    await gridApi.reload();
  }
}

async function handleCancel(row: any) {
  try {
    await cancelCampaign(row.id);
    notification.success({
      message: $t('page.campaign.cancelSuccess'),
    });
  } catch {
    notification.error({
      message: $t('page.campaign.cancelFailed'),
    });
  } finally {
    await gridApi.reload();
  }
}

function canSend(row: Campaign) {
  return ['DRAFT', 'CANCELLED', 'FAILED'].includes(normalizeStatus(row.status));
}

function canCancel(row: Campaign) {
  return ['DRAFT', 'SCHEDULED'].includes(normalizeStatus(row.status));
}

function canEdit(row: Campaign) {
  return ['DRAFT', 'CANCELLED'].includes(normalizeStatus(row.status));
}

async function handleDelete(row: any) {
  try {
    await deleteCampaign(row.id);
    notification.success({
      message: $t('ui.notification.delete_success'),
    });
    await gridApi.reload();
  } catch {
    notification.error({
      message: $t('ui.notification.delete_failed'),
    });
  }
}
</script>

<template>
  <Page auto-content-height>
    <Grid :table-title="$t('menu.campaign.moduleName')">
      <template #toolbar-tools>
        <a-button class="mr-2" type="primary" @click="handleCreate">
          {{ $t('page.campaign.button.create') }}
        </a-button>
      </template>
      <template #status="{ row }">
        <a-tag :color="statusColor[normalizeStatus(row.status)] || 'default'">
          {{
            normalizeStatus(row.status) && statusText[normalizeStatus(row.status)]
              ? $t(statusText[normalizeStatus(row.status)] as string)
              : row.status
          }}
        </a-tag>
      </template>
      <template #action="{ row }">
        <a-popconfirm
          v-if="canSend(row)"
          :cancel-text="$t('ui.button.cancel')"
          :ok-text="$t('ui.button.ok')"
          :title="$t('page.campaign.sendConfirm')"
          @confirm="handleSend(row)"
        >
          <a-button
            type="link"
            size="small"
            :icon="h(LucideSend)"
          >
            {{ $t('page.campaign.send') }}
          </a-button>
        </a-popconfirm>
        <a-popconfirm
          v-if="canCancel(row)"
          :cancel-text="$t('ui.button.cancel')"
          :ok-text="$t('ui.button.ok')"
          :title="$t('page.campaign.cancelConfirm')"
          @confirm="handleCancel(row)"
        >
          <a-button
            type="link"
            size="small"
            :icon="h(LucideRocket)"
          >
            {{ $t('page.campaign.cancel') }}
          </a-button>
        </a-popconfirm>
        <a-button
          v-if="canEdit(row)"
          type="link"
          size="small"
          :icon="h(LucideFilePenLine)"
          @click.stop="handleEdit(row)"
        >
          {{ $t('common.edit') }}
        </a-button>
        <a-popconfirm
          :cancel-text="$t('ui.button.cancel')"
          :ok-text="$t('ui.button.ok')"
          :title="
            $t('ui.text.do_you_want_delete', {
              moduleName: $t('menu.campaign.moduleName'),
            })
          "
          @confirm="handleDelete(row)"
        >
          <a-button danger size="small" type="link" :icon="h(LucideTrash2)">
            {{ $t('common.delete') }}
          </a-button>
        </a-popconfirm>
      </template>
    </Grid>
    <Drawer />
  </Page>
</template>

<style scoped></style>
