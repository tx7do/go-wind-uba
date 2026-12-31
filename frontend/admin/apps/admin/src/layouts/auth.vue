<script lang="ts" setup>
// 对齐 go-wind-admin：登录等认证页左上角不放重复品牌信息，仅保留右上角工具栏与居中品牌区。
import { computed } from 'vue';

import { AuthPageLayout } from '@vben/layouts';

import { $t } from '#/locales';

const brandFeatures = computed(() => [
  { icon: 'lucide:activity', label: $t('authentication.brandFeatureCollect') },
  { icon: 'lucide:bar-chart-3', label: $t('authentication.brandFeatureModels') },
  { icon: 'lucide:target', label: $t('authentication.brandFeatureGrowth') },
  { icon: 'lucide:shield-check', label: $t('authentication.brandFeatureSecurity') },
]);
</script>

<template>
  <AuthPageLayout
    brand-wordmark="GOWIND UBA"
    :features="brandFeatures"
    :page-description="$t('authentication.pageDesc')"
    :page-title="$t('authentication.pageTitle')"
  >
    <!-- 自定义工具栏 -->
    <!-- <template #toolbar></template> -->
  </AuthPageLayout>
</template>
