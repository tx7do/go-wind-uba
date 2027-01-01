<script lang="ts" setup>
const { mutateAsync: createRiskRule } = useCreateRiskRule();
const { mutateAsync: updateRiskRule } = useUpdateRiskRule();
import { computed, ref } from 'vue';

import { useVbenDrawer } from '@vben/common-ui';
import { $t } from '@vben/locales';

import { notification } from 'ant-design-vue';

import { useVbenForm } from '#/adapter/form';
import {
  riskLevelDict,
  riskTypeDict,
  useCreateRiskRule,
  useUpdateRiskRule,
} from '#/api';
const data = ref();

const getTitle = computed(() =>
  data.value?.create
    ? $t('page.riskRule.button.create')
    : $t('page.riskRule.button.update'),
);

// const isCreate = computed(() => data.value?.create);

const [BaseForm, baseFormApi] = useVbenForm({
  showDefaultActions: false,
  schema: [
    {
      component: 'Input',
      fieldName: 'name',
      label: $t('page.riskRule.name'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Input',
      fieldName: 'code',
      label: $t('page.riskRule.code'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Textarea',
      fieldName: 'description',
      label: $t('page.riskRule.description'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'riskType',
      label: $t('page.riskRule.riskType'),
      componentProps: {
        class: 'w-full',
        options: riskTypeDict(),
        placeholder: $t('ui.placeholder.select'),
        filterOption: (input: string, option: any) =>
          option.label.toLowerCase().includes(input.toLowerCase()),
        allowClear: true,
        showSearch: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'defaultLevel',
      label: $t('page.riskRule.defaultLevel'),
      componentProps: {
        options: riskLevelDict(),
        placeholder: $t('ui.placeholder.select'),
        class: 'w-full',
        filterOption: (input: string, option: any) =>
          option.label.toLowerCase().includes(input.toLowerCase()),
        allowClear: true,
        showSearch: true,
      },
    },
    {
      component: 'InputNumber',
      fieldName: 'priority',
      label: $t('page.riskRule.priority'),
      rules: 'required',
      componentProps: {
        class: 'w-full',
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Switch',
      fieldName: 'enabled',
      label: $t('page.riskRule.enabled'),
      defaultValue: true,
    },
  ],
});

const [Drawer, drawerApi] = useVbenDrawer({
  onCancel() {
    drawerApi.close();
  },

  async onConfirm() {

    // 校验输入的数据
    const validate = await baseFormApi.validate();
    if (!validate.valid) {
      return;
    }

    setLoading(true);

    // 获取表单数据
    const values = await baseFormApi.getValues();


    try {
      await (data.value?.create
        ? createRiskRule(values)
        : updateRiskRule({ id: data.value.row.id, values: values }));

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
      baseFormApi.updateSchema([
        { fieldName: 'riskType', componentProps: { options: riskTypeDict() } },
        {
          fieldName: 'defaultLevel',
          componentProps: { options: riskLevelDict() },
        },
      ]);
      if (data.value?.create) {
        await baseFormApi.resetForm();
      } else {
        await baseFormApi.setValues(data.value?.row);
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
