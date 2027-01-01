<script lang="ts" setup>
import type { ubaservicev1_WebhookDeliveryLog as DeliveryLog } from '#/generated/api/admin/service/v1';

import { ref } from 'vue';

import { useVbenDrawer } from '@vben/common-ui';

import { apiClient } from '#/api/client';
import { $t } from '#/locales';

const logs = ref<DeliveryLog[]>([]);
const loading = ref(false);

async function load(webhookId: number) {
  loading.value = true;
  try {
    const resp = await apiClient.webhookService.ListDeliveryLogs({
      webhookId,
      limit: 100,
    } as any);
    logs.value = (resp.items || []) as DeliveryLog[];
  } finally {
    loading.value = false;
  }
}

const [Drawer, drawerApi] = useVbenDrawer({
  onOpenChange(isOpen) {
    if (isOpen) {
      const data = drawerApi.getData<Record<string, any>>();
      load(data?.row?.id || 0);
    }
  },
});
</script>

<template>
  <Drawer
    :show-confirm-button="false"
    :title="$t('page.webhook.deliveryLogs')"
    class="w-[860px]"
  >
    <a-spin :spinning="loading">
      <vxe-table
        :column-config="{ resizable: true }"
        :data="logs"
        :max-height="460"
        :row-config="{ keyField: 'id' }"
        border="inner"
        round
        show-overflow
        size="small"
      >
        <vxe-column
          :title="$t('page.webhook.log.eventType')"
          :width="130"
          field="eventType"
        />
        <vxe-column
          :title="$t('page.webhook.log.success')"
          :width="90"
          field="success"
        >
          <template #default="{ row }">
            <a-tag :color="row.success ? 'green' : 'red'">
              {{
                row.success ? $t('page.webhook.log.ok') : $t('page.webhook.log.failed')
              }}
            </a-tag>
          </template>
        </vxe-column>
        <vxe-column
          :title="$t('page.webhook.log.statusCode')"
          :width="100"
          field="statusCode"
        />
        <vxe-column
          :title="$t('page.webhook.log.retryCount')"
          :width="90"
          field="retryCount"
        />
        <vxe-column
          :title="$t('page.webhook.log.errorMessage')"
          :min-width="200"
          field="errorMessage"
        >
          <template #default="{ row }">
            {{ row.errorMessage || '-' }}
          </template>
        </vxe-column>
        <vxe-column
          :title="$t('page.webhook.log.sentAt')"
          :width="170"
          field="sentAt"
        >
          <template #default="{ row }">
            {{ row.sentAt ? new Date(row.sentAt).toLocaleString() : '-' }}
          </template>
        </vxe-column>
      </vxe-table>
    </a-spin>
  </Drawer>
</template>
