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

const buckets = computed(() =>
  (props.data?.buckets ?? [])
    .filter((b) => Number(b.value ?? 0) > 0)
    .sort((a, b) => Number(a.value ?? 0) - Number(b.value ?? 0)),
);

const hasData = computed(() => buckets.value.length > 0);

function render() {
  if (!hasData.value) return;
  const labels = buckets.value.map((b) => b.label || 'unknown');
  const values = buckets.value.map((b) => Number(b.value ?? 0));
  const axisColor = isDark.value ? '#94a3b8' : '#475569';
  const splitColor = isDark.value
    ? 'rgba(148, 163, 184, 0.1)'
    : 'rgba(15, 23, 42, 0.06)';

  renderEcharts({
    backgroundColor: 'transparent',
    grid: { bottom: 8, containLabel: true, left: 4, right: 20, top: 8 },
    series: [
      {
        barMaxWidth: 16,
        data: values,
        itemStyle: {
          borderRadius: [0, 4, 4, 0],
          color: '#3b82f6',
        },
        name: '触发次数',
        type: 'bar',
      },
    ],
    tooltip: {
      backgroundColor: isDark.value ? '#161f30' : '#ffffff',
      borderColor: isDark.value ? '#263349' : '#e5eaf2',
      textStyle: { color: isDark.value ? '#f8fafc' : '#0f172a' },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: { color: axisColor },
      splitLine: { lineStyle: { color: splitColor, type: 'dashed' } },
      type: 'value',
    },
    yAxis: {
      axisLabel: { color: axisColor, width: 100, overflow: 'truncate' },
      axisLine: { show: false },
      axisTick: { show: false },
      data: labels,
      type: 'category',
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
    <a-empty description="暂无事件排行" />
  </div>
</template>
