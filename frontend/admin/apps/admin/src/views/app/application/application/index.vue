<script lang="ts" setup>const { mutateAsync: deleteApplication } = useDeleteApplication();
import type { VxeGridListeners, VxeGridProps } from '#/adapter/vxe-table';
import type { ubaservicev1_Application as Application } from '#/generated/api/admin/service/v1';

import { h } from 'vue';

import { Page, useVbenDrawer } from '@vben/common-ui';
import { LucideFilePenLine, LucideTrash2 } from '@vben/icons';

import { notification } from 'ant-design-vue';

import { useVbenVxeGrid } from '#/adapter/vxe-table';
import { $t } from '#/locales';
import { PaginationQuery, appPlatformToName, appTypeDict, appTypeToName, applicationTypeToColor, enableBoolToColor, enableBoolToName, fetchListApplications, platformToColor, statusList, statusToColor, statusToName, useDeleteApplication } from '#/api';
import ApplicationDrawer from './application-drawer.vue';
const formOptions = {
  collapsed: true,
  showCollapseButton: true,
  submitOnEnter: true,
  schema: [
    {
      component: 'Input',
      fieldName: 'appId',
      label: $t('page.application.appId'),
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Input',
      fieldName: 'name',
      label: $t('page.application.name'),
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'type',
      label: $t('page.application.type'),
      componentProps: {
        options: appTypeDict(),
        placeholder: $t('ui.placeholder.select'),
        filterOption: (input: string, option: any) =>
          option.label.toLowerCase().includes(input.toLowerCase()),
        allowClear: true,
        showSearch: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'status',
      label: $t('ui.table.status'),
      componentProps: {
        options: statusList,
        placeholder: $t('ui.placeholder.select'),
        filterOption: (input: string, option: any) =>
          option.label.toLowerCase().includes(input.toLowerCase()),
        allowClear: true,
        showSearch: true,
      },
    },
  ],
};

const gridOptions: VxeGridProps<Application> = {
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
        return await fetchListApplications(new PaginationQuery({ paging: { page: page.currentPage, pageSize: page.pageSize }, formValues: formValues }));
      },
    },
  },
  columns: [
    {
      title: $t('page.application.appId'),
      field: 'appId',
      minWidth: 150,
      fixed: 'left',
      align: 'left',
    },
    {
      title: $t('page.application.name'),
      field: 'name',
      minWidth: 150,
      align: 'left',
    },
    {
      title: $t('page.application.appKey'),
      field: 'appKey',
      minWidth: 160,
      align: 'left',
    },
    {
      title: $t('page.application.type'),
      field: 'type',
      minWidth: 90,
      slots: {
        default: 'type',
      },
    },
    {
      title: $t('page.application.status'),
      field: 'status',
      minWidth: 90,
      slots: { default: 'status' },
    },
    {
      title: $t('page.application.platforms'),
      field: 'platforms',
      align: 'left',
      minWidth: 180,
      slots: {
        default: 'platforms',
      },
    },
    {
      title: $t('page.application.remark'),
      field: 'remark',
      minWidth: 150,
      align: 'left',
    },
    {
      title: $t('page.application.webhookUrl'),
      field: 'webhookUrl',
      minWidth: 200,
      align: 'left',
    },
    {
      title: $t('page.application.desensitize'),
      field: 'desensitize',
      minWidth: 110,
      slots: {
        default: 'desensitize',
      },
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
      minWidth: 160,
    },
  ],
};

const gridEvents: VxeGridListeners<Application> = {};

const [Grid, gridApi] = useVbenVxeGrid({
  gridOptions,
  formOptions,
  gridEvents,
});

const [Drawer, drawerApi] = useVbenDrawer({
  // 连接抽离的组件
  connectedComponent: ApplicationDrawer,

  onOpenChange(isOpen: boolean) {
    if (!isOpen) {
      // 关闭时，重载表格数据
      gridApi.reload();
    }
  },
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

/* 删除 */
async function handleDelete(row: any) {

  try {
    await deleteApplication(row.id );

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
    <Grid :table-title="$t('menu.application.applications')">
      <template #toolbar-tools>
        <a-button class="mr-2" type="primary" @click="handleCreate">
          {{ $t('page.application.button.create') }}
        </a-button>
      </template>
      <template #type="{ row }">
        <a-tag :color="applicationTypeToColor(row.type)">
          {{ appTypeToName(row.type) }}
        </a-tag>
      </template>
      <template #platforms="{ row }">
        <a-tag
          v-for="item in row.platforms"
          :key="item"
          :color="platformToColor(item)"
        >
          {{ appPlatformToName(item) }}
        </a-tag>
      </template>
      <template #status="{ row }">
        <a-tag :color="statusToColor(row.status)">
          {{ statusToName(row.status) }}
        </a-tag>
      </template>
      <template #desensitize="{ row }">
        <a-tag :color="enableBoolToColor(row.desensitize)">
          {{ enableBoolToName(row.desensitize) }}
        </a-tag>
      </template>
      <template #action="{ row }">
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
              moduleName: $t('page.application.moduleName'),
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
