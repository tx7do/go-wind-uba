<script lang="ts" setup>
import type { ubaservicev1_EventTrendResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, onMounted, ref, watch } from 'vue';

import { usePreferences } from '@vben/preferences';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';

import dayjs from 'dayjs';

import { $t } from '#/locales';

interface Props {
  data?: ubaservicev1_EventTrendResponse;
}

const props = defineProps<Props>();
const { isDark } = usePreferences();

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const hasData = computed(() => {
  const pts = props.data?.points ?? [];
  return pts.length > 0 && pts.some((p) => Number(p.value ?? 0) > 0);
});

function render() {
  if (!hasData.value) return;
  const points = props.data?.points ?? [];
  const xData = points.map((p) =>
    dayjs(Number(p.timestamp ?? 0)).format('MM-DD'),
  );
  const yData = points.map((p) => Number(p.value ?? 0));
  const axisColor = isDark.value ? '#64748b' : '#94a3b8';
  const splitColor = isDark.value
    ? 'rgba(148, 163, 184, 0.12)'
    : 'rgba(15, 23, 42, 0.06)';

  renderEcharts({
    backgroundColor: 'transparent',
    grid: { bottom: 10, containLabel: true, left: 8, right: 16, top: 16 },
    series: [
      {
        areaStyle: {
          color: {
            colorStops: [
              { color: 'rgba(0, 107, 230, 0.28)', offset: 0 },
              { color: 'rgba(0, 107, 230, 0.01)', offset: 1 },
            ],
            type: 'linear',
            x: 0,
            x2: 0,
            y: 0,
            y2: 1,
          },
        },
        data: yData,
        itemStyle: { color: '#3b82f6' },
        lineStyle: { color: '#3b82f6', width: 2.5 },
        name: $t('page.analytics.eventCount'),
        showSymbol: points.length <= 14,
        smooth: true,
        symbolSize: 6,
        type: 'line',
      },
    ],
    tooltip: {
      axisPointer: { lineStyle: { color: '#3b82f6', type: 'dashed', width: 1 } },
      backgroundColor: isDark.value ? '#161f30' : '#ffffff',
      borderColor: isDark.value ? '#263349' : '#e5eaf2',
      borderWidth: 1,
      extraCssText: isDark.value
        ? 'background:#161f30 !important;border:1px solid #263349 !important;color:#f8fafc !important;box-shadow:0 8px 24px rgba(0,0,0,0.55) !important;border-radius:8px !important;'
        : 'background:#ffffff !important;border:1px solid #e5eaf2 !important;color:#0f172a !important;box-shadow:0 8px 24px rgba(15,23,42,0.08) !important;border-radius:8px !important;',
      textStyle: { color: isDark.value ? '#f8fafc' : '#0f172a', fontSize: 12 },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: { color: axisColor },
      axisLine: { lineStyle: { color: splitColor } },
      axisTick: { show: false },
      boundaryGap: false,
      data: xData,
      type: 'category',
    },
    yAxis: {
      axisLabel: { color: axisColor },
      splitLine: { lineStyle: { color: splitColor, type: 'dashed' } },
      splitNumber: 4,
      type: 'value',
    },
  });
}

onMounted(() => nextTick(render));
watch(
  [() => props.data, isDark],
  () => nextTick(render),
  { deep: true },
);
</script>

<template>
  <div v-if="hasData" class="h-full w-full">
    <EchartsUI ref="chartRef" height="100%" width="100%" />
  </div>
  <div v-else class="flex h-full flex-col items-center justify-center gap-2">
    <a-empty :description="$t('page.analytics.noEventsInRange')" />
  </div>
</template>
