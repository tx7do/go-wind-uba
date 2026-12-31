<script lang="ts" setup>
import type { ubaservicev1_GroupByResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, onMounted, ref, watch } from 'vue';

import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

interface Props {
  data?: ubaservicev1_GroupByResponse;
}

const props = defineProps<Props>();
const { isDark } = usePreferences();

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const items = computed(() =>
  (props.data?.buckets ?? [])
    .map((b) => ({ name: b.label || 'unknown', value: Number(b.value ?? 0) }))
    .filter((i) => i.value > 0)
    .sort((a, b) => a.value - b.value),
);

const hasData = computed(() => items.value.length > 0);

function render() {
  if (!hasData.value) return;
  renderEcharts({
    backgroundColor: 'transparent',
    legend: {
      bottom: 0,
      left: 'center',
      textStyle: { color: isDark.value ? '#94a3b8' : '#475569' },
    },
    series: [
      {
        center: ['50%', '44%'],
        color: [
          '#06b6d4',
          '#3b82f6',
          '#10b981',
          '#8b5cf6',
          '#f59e0b',
          '#f43f5e',
        ],
        data: items.value,
        itemStyle: {
          borderColor: isDark.value ? '#111827' : '#ffffff',
          borderRadius: 6,
          borderWidth: 2,
        },
        label: { show: false },
        labelLine: { show: false },
        name: '渠道',
        radius: ['46%', '72%'],
        type: 'pie',
      },
    ],
    tooltip: {
      backgroundColor: isDark.value ? '#161f30' : '#ffffff',
      borderColor: isDark.value ? '#263349' : '#e5eaf2',
      textStyle: { color: isDark.value ? '#f8fafc' : '#0f172a' },
      trigger: 'item',
    },
  });
}

onMounted(() => nextTick(render));
watch([() => props.data, isDark], () => nextTick(render), { deep: true });
</script>

<template>
  <div v-if="hasData" class="h-full w-full">
    <EchartsUI ref="chartRef" />
  </div>
  <div v-else class="flex h-full items-center justify-center">
    <a-empty description="暂无渠道数据" />
  </div>
</template>
