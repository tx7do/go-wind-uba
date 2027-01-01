<script lang="ts" setup>
const { mutateAsync: createTagDefinition } = useCreateTagDefinition();
const { mutateAsync: updateTagDefinition } = useUpdateTagDefinition();
import { computed, ref } from 'vue';

import { useVbenDrawer } from '@vben/common-ui';
import { $t } from '@vben/locales';

import { notification } from 'ant-design-vue';

import { useVbenForm } from '#/adapter/form';
import { tagCategoryDict, tagTypeDict, useCreateTagDefinition, useUpdateTagDefinition } from '#/api';
const data = ref();

const getTitle = computed(() =>
  data.value?.create
    ? $t('page.tagDefinition.button.create')
    : $t('page.tagDefinition.button.update'),
);

// const isCreate = computed(() => data.value?.create);

const [BaseForm, baseFormApi] = useVbenForm({
  showDefaultActions: false,
  schema: [
    {
      component: 'Input',
      fieldName: 'name',
      label: $t('page.tagDefinition.name'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Input',
      fieldName: 'code',
      label: $t('page.tagDefinition.code'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Textarea',
      fieldName: 'description',
      label: $t('page.tagDefinition.description'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'category',
      label: $t('page.tagDefinition.category'),
      rules: 'selectRequired',
      componentProps: {
        options: tagCategoryDict(),
        class: 'w-full',
        placeholder: $t('ui.placeholder.select'),
        filterOption: (input: string, option: any) =>
          option.label.toLowerCase().includes(input.toLowerCase()),
        allowClear: true,
        showSearch: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'tagType',
      label: $t('page.tagDefinition.tagType'),
      rules: 'selectRequired',
      componentProps: {
        options: tagTypeDict(),
        class: 'w-full',
        placeholder: $t('ui.placeholder.select'),
        filterOption: (input: string, option: any) =>
          option.label.toLowerCase().includes(input.toLowerCase()),
        allowClear: true,
        showSearch: true,
      },
    },
    {
      component: 'Switch',
      fieldName: 'isSystem',
      label: $t('page.tagDefinition.isSystem'),
      defaultValue: false,
    },
    {
      component: 'Switch',
      fieldName: 'isDynamic',
      label: $t('page.tagDefinition.isDynamic'),
      defaultValue: false,
    },
    {
      component: 'InputNumber',
      fieldName: 'refreshIntervalSeconds',
      label: $t('page.tagDefinition.refreshIntervalSeconds'),
      rules: 'required',
      componentProps: {
        addonAfter: 's',
        class: 'w-full',
        min: 0,
        precision: 0,
        placeholder: $t('ui.placeholder.input'),
      },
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
        ? createTagDefinition(values)
        : updateTagDefinition({ id: data.value.row.id, values: values, }));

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
        { fieldName: 'category', componentProps: { options: tagCategoryDict() } },
        { fieldName: 'tagType', componentProps: { options: tagTypeDict() } },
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
