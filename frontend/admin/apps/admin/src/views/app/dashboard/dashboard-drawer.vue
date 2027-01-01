<script lang="ts" setup>
import { computed, ref, watch } from 'vue';

import { useVbenDrawer } from '@vben/common-ui';
import { $t } from '@vben/locales';

import { notification } from 'ant-design-vue';

import { useVbenForm } from '#/adapter/form';
import {
  fetchListApplications,
  PaginationQuery,
  useCreateDashboard,
  useUpdateDashboard,
} from '#/api';

const { mutateAsync: createDashboard } = useCreateDashboard();
const { mutateAsync: updateDashboard } = useUpdateDashboard();
const appOptions = ref<{ label: string; value: number }[]>([]);

async function loadAppOptions() {
  try {
    const resp = await fetchListApplications(
      new PaginationQuery({ paging: { page: 1, pageSize: 100 } }),
    );
    appOptions.value = (resp?.items ?? [])
      .filter((a: any) => a.id !== undefined)
      .map((a: any) => ({
        label: a.name ? `${a.name} (#${a.id})` : `#${a.id}`,
        value: Number(a.id),
      }));
  } catch {
    appOptions.value = [];
  }
}

const data = ref();

const getTitle = computed(() =>
  data.value?.create
    ? $t('page.dashboard.button.create')
    : $t('page.dashboard.button.update'),
);

const [BaseForm, baseFormApi] = useVbenForm({
  showDefaultActions: false,
  schema: [
    {
      component: 'Input',
      fieldName: 'name',
      label: $t('page.dashboard.name'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Input',
      fieldName: 'description',
      label: $t('page.dashboard.description'),
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'appId',
      label: $t('page.dashboard.appId'),
      componentProps: {
        allowClear: true,
        class: 'w-full',
        optionFilterProp: 'label',
        options: [],
        placeholder: $t('page.dashboard.appIdPlaceholder'),
        showSearch: true,
      },
    },
    {
      component: 'Switch',
      fieldName: 'enabled',
      label: $t('page.dashboard.enabled'),
      defaultValue: true,
    },
  ],
});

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
    // 新建看板不带组件，组件在看板视图页内配置维护。
    const payload = { ...values, widgets: data.value?.row?.widgets || [] };

    try {
      await (data.value?.create
        ? createDashboard(payload)
        : updateDashboard({ id: data.value.row.id, values: payload }));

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
      void loadAppOptions();
      if (data.value?.create) {
        await baseFormApi.resetForm();
      } else {
        const row = { ...(data.value?.row || {}) };
        if (row.appId !== undefined) row.appId = Number(row.appId);
        await baseFormApi.setValues(row);
      }
      setLoading(false);
    }
  },
});

function setLoading(loading: boolean) {
  drawerApi.setState({ loading });
}
</script>

<template>
  <Drawer :title="getTitle">
    <BaseForm class="mx-4" />
  </Drawer>
</template>
