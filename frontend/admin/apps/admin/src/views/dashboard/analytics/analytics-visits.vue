<script lang="ts" setup>
import type { ubaservicev1_ActiveUsersResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, onMounted, ref, watch } from 'vue';

import { $t } from '@vben/locales';
import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import dayjs from 'dayjs';

interface Props {
  data?: ubaservicev1_ActiveUsersResponse;
}

const props = defineProps<Props>();
const { isDark } = usePreferences();

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

const points = computed(() => props.data?.points ?? []);
const hasData = computed(
  () =>
    points.value.length > 0 &&
    points.value.some(
      (p) =>
        Number(p.dau ?? 0) > 0 ||
        Number(p.wau ?? 0) > 0 ||
        Number(p.mau ?? 0) > 0,
    ),
);

function render() {
  if (!hasData.value) return;
  const xData = points.value.map((p) =>
    dayjs(Number(p.timestamp ?? 0)).format('MM-DD'),
  );
  const dau = points.value.map((p) => Number(p.dau ?? 0));
  const wau = points.value.map((p) => Number(p.wau ?? 0));
  const mau = points.value.map((p) => Number(p.mau ?? 0));
  const axisColor = isDark.value ? '#64748b' : '#94a3b8';
  const splitColor = isDark.value
    ? 'rgba(148, 163, 184, 0.12)'
    : 'rgba(15, 23, 42, 0.06)';

  renderEcharts({
    backgroundColor: 'transparent',
    grid: { bottom: 10, containLabel: true, left: 8, right: 16, top: 36 },
    legend: {
      data: [
        $t('page.analytics.dau'),
        $t('page.analytics.wau'),
        $t('page.analytics.mau'),
      ],
      textStyle: { color: isDark.value ? '#94a3b8' : '#475569' },
      top: 0,
    },
    series: [
      {
        barMaxWidth: 32,
        data: dau,
        itemStyle: { borderRadius: [4, 4, 0, 0], color: '#3b82f6' },
        name: $t('page.analytics.dau'),
        type: 'bar',
      },
      {
        data: wau,
        itemStyle: { color: '#14b8a6' },
        lineStyle: { width: 2 },
        name: $t('page.analytics.wau'),
        smooth: true,
        type: 'line',
      },
      {
        data: mau,
        itemStyle: { color: '#f59e0b' },
        lineStyle: { width: 2 },
        name: $t('page.analytics.mau'),
        smooth: true,
        type: 'line',
      },
    ],
    tooltip: {
      axisPointer: { lineStyle: { width: 1 } },
      backgroundColor: isDark.value ? '#161f30' : '#ffffff',
      borderColor: isDark.value ? '#263349' : '#e5eaf2',
      textStyle: { color: isDark.value ? '#f8fafc' : '#0f172a' },
      trigger: 'axis',
    },
    xAxis: {
      axisLabel: { color: axisColor },
      axisLine: { lineStyle: { color: splitColor } },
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
watch([() => props.data, isDark], () => nextTick(render), { deep: true });
</script>

<template>
  <div v-if="hasData" class="h-full w-full">
    <EchartsUI ref="chartRef" height="100%" width="100%" />
  </div>
  <div v-else class="flex h-full flex-col items-center justify-center gap-2">
    <a-empty :description="$t('page.analytics.noActiveUsersInRange')" />
  </div>
</template>
