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
    .sort((a, b) => b.value - a.value),
);

const total = computed(() => items.value.reduce((acc, i) => acc + i.value, 0));
const hasData = computed(() => items.value.length > 0);

function render() {
  if (!hasData.value) return;
  renderEcharts({
    backgroundColor: 'transparent',
    graphic: [
      {
        style: {
          fill: isDark.value ? '#f8fafc' : '#0f172a',
          font: 'bold 22px ui-monospace, SFMono-Regular, Menlo, monospace',
          text: String(total.value),
          textAlign: 'center',
        },
        left: 'center',
        top: '38%',
        type: 'text',
      },
      {
        style: {
          fill: isDark.value ? '#64748b' : '#94a3b8',
          font: '11px sans-serif',
          text: '活跃用户',
          textAlign: 'center',
        },
        left: 'center',
        top: '50%',
        type: 'text',
      },
    ],
    legend: {
      bottom: 0,
      itemHeight: 8,
      itemWidth: 10,
      left: 'center',
      textStyle: { color: isDark.value ? '#94a3b8' : '#475569', fontSize: 11 },
    },
    series: [
      {
        avoidLabelOverlap: false,
        center: ['50%', '44%'],
        color: [
          '#3b82f6',
          '#06b6d4',
          '#8b5cf6',
          '#10b981',
          '#f59e0b',
          '#ec4899',
        ],
        data: items.value,
        emphasis: { scale: true, scaleSize: 4 },
        itemStyle: {
          borderColor: isDark.value ? '#111827' : '#ffffff',
          borderRadius: 6,
          borderWidth: 2,
        },
        label: { show: false },
        labelLine: { show: false },
        name: '平台',
        radius: ['52%', '74%'],
        type: 'pie',
      },
    ],
    tooltip: {
      backgroundColor: isDark.value ? '#161f30' : '#ffffff',
      borderColor: isDark.value ? '#263349' : '#e5eaf2',
      formatter: '{b}: <b>{c}</b> ({d}%)',
      textStyle: { color: isDark.value ? '#f8fafc' : '#0f172a', fontSize: 12 },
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
    <a-empty description="暂无平台数据" />
  </div>
</template>
