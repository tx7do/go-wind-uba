<script lang="ts" setup>
import type { VxeGridListeners, VxeGridProps } from '#/adapter/vxe-table';
import type { ubaservicev1_ObjectDim as ObjectDim } from '#/generated/api/admin/service/v1';

import { Page } from '@vben/common-ui';

import { useVbenVxeGrid } from '#/adapter/vxe-table';
import { fetchListObjectDims, PaginationQuery } from '#/api';
import { $t } from '#/locales';
const rarityColorMap: Record<string, string> = {
  common: 'default',
  epic: 'purple',
  legendary: 'gold',
  rare: 'blue',
};

const statusColorMap: Record<string, string> = {
  active: 'success',
  inactive: 'default',
};

const formOptions = {
  collapsed: false,
  showCollapseButton: false,
  submitOnEnter: true,
  schema: [
    {
      component: 'Input',
      fieldName: 'objectName',
      label: $t('page.object.objectName'),
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'objectType',
      label: $t('page.object.objectType'),
      componentProps: {
        allowClear: true,
        options: [
          { label: 'game_item', value: 'game_item' },
          { label: 'product', value: 'product' },
          { label: 'content', value: 'content' },
          { label: 'tool', value: 'tool' },
        ],
        placeholder: $t('ui.placeholder.select'),
        showSearch: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'status',
      label: $t('page.object.status'),
      componentProps: {
        allowClear: true,
        options: [
          { label: 'active', value: 'active' },
          { label: 'inactive', value: 'inactive' },
        ],
        placeholder: $t('ui.placeholder.select'),
      },
    },
  ],
};

const gridOptions: VxeGridProps<ObjectDim> = {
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
        return await fetchListObjectDims(new PaginationQuery({ paging: { page: page.currentPage, pageSize: page.pageSize }, formValues: formValues }));
      },
    },
  },
  columns: [
    {
      title: $t('page.object.objectId'),
      field: 'objectId',
      minWidth: 100,
      fixed: 'left',
      align: 'left',
    },
    {
      title: $t('page.object.objectType'),
      field: 'objectType',
      minWidth: 150,
      align: 'left',
    },
    {
      title: $t('page.object.objectName'),
      field: 'objectName',
      minWidth: 150,
      align: 'left',
    },
    {
      title: $t('page.object.categoryPath'),
      field: 'categoryPath',
      minWidth: 200,
      align: 'left',
    },
    { title: $t('page.object.price'), field: 'price', minWidth: 100 },
    { title: $t('page.object.currency'), field: 'currency', minWidth: 100 },
    {
      title: $t('page.object.rarity'),
      field: 'rarity',
      minWidth: 100,
      slots: { default: 'rarity' },
    },
    {
      title: $t('page.object.status'),
      field: 'status',
      minWidth: 100,
      slots: { default: 'status' },
    },
    {
      title: $t('page.object.validFrom'),
      field: 'validFrom',
      minWidth: 160,
      formatter: 'formatDateTime',
    },
    {
      title: $t('page.object.validTo'),
      field: 'validTo',
      minWidth: 160,
      formatter: 'formatDateTime',
    },
    {
      title: $t('ui.table.createdAt'),
      field: 'createdAt',
      formatter: 'formatDateTime',
      minWidth: 160,
    },
  ],
};

const gridEvents: VxeGridListeners<ObjectDim> = {};

const [Grid] = useVbenVxeGrid({
  gridOptions,
  formOptions,
  gridEvents,
});
</script>

<template>
  <Page auto-content-height>
    <Grid :table-title="$t('menu.object.objects')">
      <template #rarity="{ row }">
        <a-tag :color="rarityColorMap[row.rarity] || 'default'">
          {{ row.rarity || '-' }}
        </a-tag>
      </template>
      <template #status="{ row }">
        <a-tag :color="statusColorMap[row.status] || 'default'">
          {{ row.status || '-' }}
        </a-tag>
      </template>
    </Grid>
  </Page>
</template>

<style scoped></style>
