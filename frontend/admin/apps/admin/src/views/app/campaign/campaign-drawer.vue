<script lang="ts" setup>
import { computed, ref, watch } from 'vue';

import { useVbenDrawer } from '@vben/common-ui';
import { $t } from '@vben/locales';

import { notification } from 'ant-design-vue';

import { useVbenForm } from '#/adapter/form';
import {
  fetchListApplications,
  fetchListSegments,
  PaginationQuery,
  useCreateCampaign,
  useUpdateCampaign,
} from '#/api';

const { mutateAsync: createCampaign } = useCreateCampaign();
const { mutateAsync: updateCampaign } = useUpdateCampaign();

const data = ref();
const segmentOptions = ref<{ label: string; value: number }[]>([]);
const appOptions = ref<{ label: string; value: number }[]>([]);

const getTitle = computed(() =>
  data.value?.create
    ? $t('page.campaign.button.create')
    : $t('page.campaign.button.update'),
);

const [BaseForm, baseFormApi] = useVbenForm({
  commonConfig: {
    labelWidth: 120,
  },
  showDefaultActions: false,
  schema: [
    {
      component: 'Input',
      fieldName: 'name',
      label: $t('page.campaign.name'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Input',
      fieldName: 'description',
      label: $t('page.campaign.description'),
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'appId',
      label: $t('page.campaign.appId'),
      componentProps: {
        allowClear: true,
        class: 'w-full',
        optionFilterProp: 'label',
        options: [],
        placeholder: $t('page.campaign.appIdPlaceholder'),
        showSearch: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'segmentId',
      label: $t('page.campaign.segmentId'),
      rules: 'required',
      componentProps: {
        class: 'w-full',
        options: [],
        placeholder: $t('ui.placeholder.select'),
        showSearch: true,
        optionFilterProp: 'label',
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
      component: 'Textarea',
      fieldName: 'content',
      label: $t('page.campaign.content'),
      componentProps: {
        rows: 5,
        placeholder: $t('page.campaign.contentPlaceholder'),
      },
    },
    {
      component: 'Input',
      fieldName: 'templateCode',
      label: $t('page.campaign.templateCode'),
      help: $t('page.campaign.templateHelp'),
      componentProps: {
        placeholder: 'campaign_promo',
        allowClear: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'sendMode',
      label: $t('page.campaign.sendMode'),
      defaultValue: 'CAMPAIGN_SEND_MODE_MANUAL',
      componentProps: {
        class: 'w-full',
        options: [
          { label: $t('page.campaign.mode.manual'), value: 'CAMPAIGN_SEND_MODE_MANUAL' },
          { label: $t('page.campaign.mode.scheduled'), value: 'CAMPAIGN_SEND_MODE_SCHEDULED' },
        ],
      },
    },
    {
      component: 'DatePicker',
      fieldName: 'scheduledAt',
      label: $t('page.campaign.scheduledAt'),
      dependencies: {
        triggerFields: ['sendMode'],
        if: (values) => values.sendMode === 'CAMPAIGN_SEND_MODE_SCHEDULED',
      },
      componentProps: {
        class: 'w-full',
        showTime: true,
        format: 'YYYY-MM-DD HH:mm:ss',
        placeholder: $t('ui.placeholder.select'),
      },
    },
  ],
});

watch(
  segmentOptions,
  (opts) => {
    baseFormApi.updateSchema([
      { fieldName: 'segmentId', componentProps: { options: opts } },
    ]);
  },
  { immediate: true },
);

watch(
  appOptions,
  (opts) => {
    baseFormApi.updateSchema([
      { fieldName: 'appId', componentProps: { options: opts } },
    ]);
  },
  { immediate: true },
);

const [Drawer, drawerApi] = useVbenDrawer({
  onCancel() {
    drawerApi.close();
  },

  async onConfirm() {
    const validate = await baseFormApi.validate();
    if (!validate.valid) {
      return;
    }

    setLoading(true);

    const values = await baseFormApi.getValues();

    // scheduledAt: DatePicker dayjs → RFC3339
    const payload: Record<string, any> = { ...values };
    if (values.scheduledAt?.toISOString) {
      payload.scheduledAt = values.scheduledAt.toISOString();
    }
    if (values.sendMode !== 'CAMPAIGN_SEND_MODE_SCHEDULED') {
      delete payload.scheduledAt;
    }
    if (data.value?.create) {
      delete payload.status;
    } else if (data.value?.row?.status) {
      payload.status = data.value.row.status;
    }

    try {
      await (data.value?.create
        ? createCampaign(payload)
        : updateCampaign({ id: data.value.row.id, values: payload }));

      notification.success({
        message: data.value?.create
          ? $t('ui.notification.create_success')
          : $t('ui.notification.update_success'),
      });
    } catch {
      notification.error({
        message: data.value?.create
          ? $t('ui.notification.create_failed')
          : $t('ui.notification.update_failed'),
      });
    } finally {
      drawerApi.close();
      setLoading(false);
    }
  },

  async onOpenChange(isOpen) {
    if (isOpen) {
      data.value = drawerApi.getData<Record<string, any>>();
      if (data.value?.create) {
        await baseFormApi.resetForm();
      } else {
        const row = { ...(data.value?.row || {}) };
        if (row.segmentId !== undefined) row.segmentId = Number(row.segmentId);
        if (row.appId !== undefined) row.appId = Number(row.appId);
        await baseFormApi.setValues(row);
      }
      setLoading(false);

      fetchListSegments(
        new PaginationQuery({ paging: { page: 1, pageSize: 200 } }),
      )
        .then((resp) => {
          segmentOptions.value = (resp.items || []).map((seg: any) => ({
            label: seg.name,
            value: Number(seg.id),
          }));
        })
        .catch(() => {
          segmentOptions.value = [];
        });

      fetchListApplications(
        new PaginationQuery({ paging: { page: 1, pageSize: 100 } }),
      )
        .then((resp) => {
          appOptions.value = (resp.items || [])
            .filter((a: any) => a.id !== undefined)
            .map((a: any) => ({
              label: a.name ? `${a.name} (#${a.id})` : `#${a.id}`,
              value: Number(a.id),
            }));
        })
        .catch(() => {
          appOptions.value = [];
        });
    }
  },
});
function setLoading(loading: boolean) {
  drawerApi.setState({ loading });
}
</script>

<template>
  <Drawer :title="getTitle" class="w-[560px]">
    <BaseForm class="mx-4" />
  </Drawer>
</template>
