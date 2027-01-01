<script lang="ts" setup>
import { computed, h, ref, watch } from 'vue';

import { useVbenDrawer } from '@vben/common-ui';
import { $t } from '@vben/locales';

import { notification, Upload } from 'ant-design-vue';
import { Upload as UploadIcon } from 'lucide-vue-next';

import { useVbenForm } from '#/adapter/form';
import {
  fetchListApplications,
  PaginationQuery,
  useCreateImportJob,
} from '#/api';

const { mutateAsync: createJob } = useCreateImportJob();

const data = ref();
const fileContent = ref('');
const selectedFileName = ref('');
const appOptions = ref<{ label: string; value: string }[]>([]);

async function loadAppOptions() {
  try {
    const resp = await fetchListApplications(
      new PaginationQuery({ paging: { page: 1, pageSize: 100 } }),
    );
    appOptions.value = (resp?.items ?? [])
      .filter((a: any) => a.appId)
      .map((a: any) => ({
        label: a.name ? `${a.name} (${a.appId})` : a.appId,
        value: String(a.appId),
      }));
  } catch {
    appOptions.value = [];
  }
}

const getTitle = computed(() => $t('page.importJob.button.create'));

const [BaseForm, baseFormApi] = useVbenForm({
  showDefaultActions: false,
  schema: [
    {
      component: 'Input',
      fieldName: 'name',
      label: $t('page.importJob.name'),
      rules: 'required',
      componentProps: {
        placeholder: 'import_20261015',
        allowClear: true,
      },
    },
    {
      component: 'Select',
      fieldName: 'appId',
      label: $t('page.importJob.appId'),
      componentProps: {
        allowClear: true,
        class: 'w-full',
        optionFilterProp: 'label',
        options: [],
        placeholder: 'demo_app_001',
        showSearch: true,
      },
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

function handleBeforeUpload(file: File) {
  selectedFileName.value = file.name;
  const reader = new FileReader();
  reader.onload = () => {
    fileContent.value = reader.result as string;
  };
  reader.readAsText(file);
  return false;
}

const [Drawer, drawerApi] = useVbenDrawer({
  onCancel() {
    drawerApi.close();
  },

  async onConfirm() {
    const validate = await baseFormApi.validate();
    if (!validate.valid) {
      return;
    }

    const values = await baseFormApi.getValues();
    const eventsJson = fileContent.value || (values.eventsJson as string) || '';
    if (!eventsJson.trim()) {
      notification.error({ message: $t('page.importJob.emptyEvents') });
      return;
    }

    // 校验 JSON 格式
    try {
      const parsed = JSON.parse(eventsJson);
      if (!Array.isArray(parsed)) {
        notification.error({ message: $t('page.importJob.notArray') });
        return;
      }
    } catch {
      notification.error({ message: $t('page.importJob.invalidJson') });
      return;
    }

    drawerApi.setState({ loading: true });

    try {
      await createJob({
        name: values.name,
        appId: values.appId,
        eventsJson,
      });
      notification.success({ message: $t('ui.notification.create_success') });
    } catch {
      notification.error({ message: $t('ui.notification.create_failed') });
    } finally {
      drawerApi.close();
      drawerApi.setState({ loading: false });
    }
  },

  async onOpenChange(isOpen) {
    if (isOpen) {
      data.value = drawerApi.getData<Record<string, any>>();
      void loadAppOptions();
      await baseFormApi.resetForm();
      fileContent.value = '';
      selectedFileName.value = '';
      drawerApi.setState({ loading: false });
    }
  },
});
</script>

<template>
  <Drawer :title="getTitle" class="w-[560px]">
    <BaseForm class="mx-4" />
    <div class="mx-4 mt-4">
      <label class="mb-2 block text-sm font-medium">
        {{ $t('page.importJob.eventsFile') }}
      </label>
      <div class="flex flex-wrap items-center gap-3">
        <Upload
          :before-upload="handleBeforeUpload"
          :multiple="false"
          :show-upload-list="false"
          accept=".json"
        >
          <a-button :icon="h(UploadIcon)">
            {{ $t('page.importJob.eventsFile') }}
          </a-button>
        </Upload>
        <span
          v-if="selectedFileName"
          class="text-foreground font-mono text-xs"
        >
          {{ selectedFileName }}
        </span>
      </div>
      <p class="text-muted-foreground mt-2 text-xs">
        {{ $t('page.importJob.fileHint') }}
      </p>
    </div>
  </Drawer>
</template>
