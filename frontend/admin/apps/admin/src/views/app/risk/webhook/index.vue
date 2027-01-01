<script lang="ts" setup>
import type { VxeGridListeners, VxeGridProps } from '#/adapter/vxe-table';
import type { ubaservicev1_Webhook as Webhook } from '#/generated/api/admin/service/v1';

import { h } from 'vue';

import { Page, useVbenDrawer } from '@vben/common-ui';
import { LucideFilePenLine, LucideRadio, LucideTrash2 } from '@vben/icons';

import { notification } from 'ant-design-vue';

import { useVbenVxeGrid } from '#/adapter/vxe-table';
import {
  enableBoolToColor,
  enableBoolToName,
  fetchListWebhooks,
  PaginationQuery,
  useDeleteWebhook,
} from '#/api';
import { $t } from '#/locales';

import DeliveryLogsDrawer from './delivery-logs-drawer.vue';
import WebhookDrawer from './webhook-drawer.vue';

const { mutateAsync: deleteWebhook } = useDeleteWebhook();

const formOptions = {
  collapsed: false,
  showCollapseButton: false,
  submitOnEnter: true,
  schema: [
    {
      component: 'Input',
      fieldName: 'name',
      label: $t('page.webhook.name'),
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Input',
      fieldName: 'url',
      label: $t('page.webhook.url'),
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Input',
      fieldName: 'appId',
      label: $t('page.webhook.appId'),
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
  ],
};

const gridOptions: VxeGridProps<Webhook> = {
  height: 'auto',
  stripe: true,
  autoResize: true,
  toolbarConfig: {
    custom: true,
    export: true,
    refresh: true,
    zoom: true,
  },
  exportConfig: {},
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
        return await fetchListWebhooks(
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
      title: $t('page.webhook.name'),
      field: 'name',
      minWidth: 150,
      fixed: 'left',
      align: 'left',
    },
    {
      title: $t('page.webhook.url'),
      field: 'url',
      minWidth: 300,
      align: 'left',
    },
    {
      title: $t('page.webhook.secret'),
      field: 'secret',
      minWidth: 200,
      align: 'left',
    },
    {
      title: $t('page.webhook.appId'),
      field: 'appId',
      minWidth: 100,
      align: 'left',
    },
    {
      title: $t('page.webhook.enabled'),
      field: 'enabled',
      minWidth: 90,
      slots: { default: 'enabled' },
    },
    {
      title: $t('page.webhook.lastTriggeredAt'),
      field: 'lastTriggeredAt',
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
      minWidth: 230,
    },
  ],
};

const gridEvents: VxeGridListeners<Webhook> = {};

const [Grid, gridApi] = useVbenVxeGrid({
  gridOptions,
  formOptions,
  gridEvents,
});

const [Drawer, drawerApi] = useVbenDrawer({
  // 连接抽离的组件
  connectedComponent: WebhookDrawer,

  onOpenChange(isOpen: boolean) {
    if (!isOpen) {
      // 关闭时，重载表格数据
      gridApi.reload();
    }
  },
});

const [LogsDrawer, logsDrawerApi] = useVbenDrawer({
  connectedComponent: DeliveryLogsDrawer,
});

function openDrawer(create: boolean, row?: any) {
  drawerApi.setData({
    create,
    row,
  });
  drawerApi.open();
}

/* 创建 */
function handleCreate() {
  openDrawer(true);
}

/* 编辑 */
function handleEdit(row: any) {
  openDrawer(false, row);
}

/* 投递日志 */
function handleViewLogs(row: any) {
  logsDrawerApi.setData({ row });
  logsDrawerApi.open();
}

/* 删除 */
async function handleDelete(row: any) {
  try {
    await deleteWebhook(row.id);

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
    <Grid :table-title="$t('menu.risk.webhook')">
      <template #toolbar-tools>
        <a-button class="mr-2" type="primary" @click="handleCreate">
          {{ $t('page.webhook.button.create') }}
        </a-button>
      </template>
      <template #enabled="{ row }">
        <a-tag :color="enableBoolToColor(row.enabled)">
          {{ enableBoolToName(row.enabled) }}
        </a-tag>
      </template>
      <template #action="{ row }">
        <a-button
          type="link"
          size="small"
          :icon="h(LucideRadio)"
          @click.stop="handleViewLogs(row)"
        >
          {{ $t('page.webhook.deliveryLogs') }}
        </a-button>
        <a-button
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
              moduleName: $t('menu.risk.webhook'),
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
    <LogsDrawer />
  </Page>
</template>

<style scoped></style>
