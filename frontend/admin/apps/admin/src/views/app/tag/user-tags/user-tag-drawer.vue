<script lang="ts" setup>
import { computed, ref, watch } from 'vue';

import { useVbenDrawer } from '@vben/common-ui';
import { $t } from '@vben/locales';

import { notification } from 'ant-design-vue';

import { useVbenForm } from '#/adapter/form';
import {
  fetchListTagDefinitions,
  PaginationQuery,
  useCreateUserTag,
  userTagSourceDict,
  useUpdateUserTag,
} from '#/api';

const { mutateAsync: createUserTag } = useCreateUserTag();
const { mutateAsync: updateUserTag } = useUpdateUserTag();
const tagOptions = ref<{ label: string; value: number }[]>([]);

async function loadTagOptions() {
  try {
    const resp = await fetchListTagDefinitions(
      new PaginationQuery({ paging: { page: 1, pageSize: 100 } }),
    );
    tagOptions.value = (resp?.items ?? [])
      .filter((t: any) => t.id !== undefined)
      .map((t: any) => ({
        label: t.name ? `${t.name} (${t.code})` : `${t.code} (#${t.id})`,
        value: Number(t.id),
      }));
  } catch {
    tagOptions.value = [];
  }
}

const data = ref();

const getTitle = computed(() =>
  data.value?.create
    ? $t('page.userTag.button.create')
    : $t('page.userTag.button.update'),
);

// const isCreate = computed(() => data.value?.create);

const [BaseForm, baseFormApi] = useVbenForm({
  showDefaultActions: false,
  schema: [
    {
      component: 'Input',
      fieldName: 'userId',
      label: $t('page.userTag.userId'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'tagId',
      label: $t('page.userTag.tagId'),
      rules: 'selectRequired',
      componentProps: {
        allowClear: true,
        class: 'w-full',
        optionFilterProp: 'label',
        options: [],
        placeholder: $t('ui.placeholder.select'),
        showSearch: true,
      },
    },
    {
      component: 'Input',
      fieldName: 'value',
      label: $t('page.userTag.value'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'Input',
      fieldName: 'valueLabel',
      label: $t('page.userTag.valueLabel'),
      rules: 'required',
      componentProps: {
        placeholder: $t('ui.placeholder.input'),
        allowClear: true,
      },
    },
    {
      component: 'InputNumber',
      fieldName: 'confidence',
      label: $t('page.userTag.confidence'),
      rules: 'required',
      componentProps: {
        class: 'w-full',
        min: 0,
        max: 1,
        step: 0.01,
        placeholder: $t('ui.placeholder.input'),
      },
    },
    {
      component: 'Select',
      fieldName: 'source',
      label: $t('page.userTag.source'),
      rules: 'required',
      componentProps: {
        class: 'w-full',
        options: userTagSourceDict(),
        placeholder: $t('ui.placeholder.select'),
        filterOption: (input: string, option: any) =>
          option.label.toLowerCase().includes(input.toLowerCase()),
        allowClear: true,
        showSearch: true,
      },
    },
  ],
});

watch(
  tagOptions,
  (opts) => {
    baseFormApi.updateSchema([
      { fieldName: 'tagId', componentProps: { options: opts } },
    ]);
  },
  { immediate: true },
);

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
        ? createUserTag(values)
        : updateUserTag({ id: data.value.row.id, values }));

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
      void loadTagOptions();
      baseFormApi.updateSchema([
        { fieldName: 'source', componentProps: { options: userTagSourceDict() } },
      ]);
      if (data.value?.create) {
        await baseFormApi.resetForm();
      } else {
        const row = { ...(data.value?.row || {}) };
        if (row.tagId !== undefined) row.tagId = Number(row.tagId);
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
