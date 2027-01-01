<script lang="ts" setup>
import type { VxeGridListeners, VxeGridProps } from '#/adapter/vxe-table';
import type { ubaservicev1_SegmentUser as SegmentUser } from '#/generated/api/admin/service/v1';

import { nextTick, ref } from 'vue';

import { useVbenDrawer } from '@vben/common-ui';

import { useVbenVxeGrid } from '#/adapter/vxe-table';
import { fetchListSegmentUsers } from '#/api';
import { $t } from '#/locales';

const segmentId = ref<number>(0);

const gridOptions: VxeGridProps<SegmentUser> = {
  height: 'auto',
  stripe: true,
  autoResize: true,
  pagerConfig: {},
  rowConfig: {
    isHover: true,
  },
  proxyConfig: {
    ajax: {
      query: async ({ page }) => {
        if (!segmentId.value) {
          return { items: [], total: 0 };
        }
        return await fetchListSegmentUsers({
          segmentId: segmentId.value,
          page: page.currentPage,
          pageSize: page.pageSize,
        } as any);
      },
    },
  },
  columns: [
    {
      title: $t('page.segment.userId'),
      field: 'userId',
      minWidth: 140,
    },
    {
      title: $t('page.segment.joinedAt'),
      field: 'joinedAt',
      formatter: 'formatDateTime',
      minWidth: 180,
    },
  ],
};

const gridEvents: VxeGridListeners<SegmentUser> = {};

const [Grid, gridApi] = useVbenVxeGrid({
  gridOptions,
  gridEvents,
});

const [Drawer, drawerApi] = useVbenDrawer({
  async onOpenChange(isOpen) {
    if (isOpen) {
      const data = drawerApi.getData<Record<string, any>>();
      segmentId.value = Number(data?.row?.id || 0);
      await nextTick();
      if (typeof gridApi.grid?.commitProxy === 'function') {
        await gridApi.query();
      }
    }
  },
});
</script>

<template>
  <Drawer :title="$t('page.segment.usersTitle')" class="w-[720px]">
    <Grid />
  </Drawer>
</template>
