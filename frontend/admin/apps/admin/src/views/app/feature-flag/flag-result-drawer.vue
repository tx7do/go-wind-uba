<script lang="ts" setup>
import type {
  ubaservicev1_FlagVariantResult,
} from '#/generated/api/admin/service/v1';

import { ref } from 'vue';

import { useVbenDrawer } from '@vben/common-ui';

import { $t } from '#/locales';
import { fetchFlagResult } from '#/api';

const flagId = ref<number>(0);
const variants = ref<ubaservicev1_FlagVariantResult[]>([]);
const goalEvent = ref<string>();
const loading = ref(false);

async function load() {
  loading.value = true;
  try {
    const resp = await fetchFlagResult({ id: flagId.value } as any);
    variants.value = (resp.variants || []) as ubaservicev1_FlagVariantResult[];
    goalEvent.value = resp.goalEventName;
  } finally {
    loading.value = false;
  }
}

const [Drawer, drawerApi] = useVbenDrawer({
  onOpenChange(isOpen) {
    if (isOpen) {
      const data = drawerApi.getData<Record<string, any>>();
      flagId.value = data?.row?.id || 0;
      load();
    }
  },
});
</script>

<template>
  <Drawer
    :show-confirm-button="false"
    :title="$t('page.featureFlag.resultTitle')"
    class="w-[760px]"
  >
    <a-spin :spinning="loading">
      <a-alert class="mb-4" show-icon type="info">
        <template #message>
          <span>{{ $t('page.featureFlag.resultHint') }}</span>
          <span v-if="goalEvent" class="ml-2">
            {{ $t('page.featureFlag.goalEvent') }}:
            <a-tag class="ml-1" color="blue">{{ goalEvent }}</a-tag>
          </span>
        </template>
      </a-alert>
      <vxe-table
        :column-config="{ resizable: true }"
        :data="variants"
        :row-config="{ keyField: 'variant' }"
        border="inner"
        round
        size="small"
      >
        <vxe-column
          :title="$t('page.featureFlag.variant')"
          :width="150"
          field="variant"
        >
          <template #default="{ row }">
            <a-tag :color="row.variant === 'control' ? 'default' : 'blue'">
              {{ row.variant }}
            </a-tag>
          </template>
        </vxe-column>
        <vxe-column
          :title="$t('page.featureFlag.exposedUsers')"
          :width="130"
          align="right"
          field="exposedUsers"
        />
        <vxe-column
          :title="$t('page.featureFlag.convertedUsers')"
          :width="130"
          align="right"
          field="convertedUsers"
        />
        <vxe-column
          :min-width="200"
          :title="$t('page.featureFlag.conversionRate')"
          field="conversionRate"
        >
          <template #default="{ row }">
            <div class="pr-3">
              <a-progress
                :percent="Math.round((row.conversionRate || 0) * 10000) / 100"
                size="small"
              />
            </div>
          </template>
        </vxe-column>
      </vxe-table>
    </a-spin>
  </Drawer>
</template>
