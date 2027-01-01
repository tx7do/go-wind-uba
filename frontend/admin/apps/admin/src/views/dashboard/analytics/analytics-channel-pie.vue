<script lang="ts" setup>
import type { ubaservicev1_GroupByResponse } from '#/generated/api/admin/service/v1';

import { computed, nextTick, onMounted, ref, watch } from 'vue';

import {
  EchartsUI,
  type EchartsUIType,
  useEcharts,
} from '@vben/plugins/echarts';
import { usePreferences } from '@vben/preferences';

import { $t } from '#/locales';

interface Props {
  data?: ubaservicev1_GroupByResponse;
}

const props = defineProps<Props>();
const { isDark } = usePreferences();

const chartRef = ref<EchartsUIType>();
const { renderEcharts } = useEcharts(chartRef);

// 按占比降序排列，保证最大渠道使用冷海蓝主色 #3b82f6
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
    legend: {
      bottom: 0,
      itemHeight: 8,
      itemWidth: 10,
      left: 'center',
      textStyle: { color: isDark.value ? '#94a3b8' : '#475569', fontSize: 11 },
    },
    series: [
      {
        center: ['50%', '44%'],
        color: [
          '#3b82f6',
          '#06b6d4',
          '#8b5cf6',
          '#10b981',
          '#f59e0b',
          '#f43f5e',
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
        name: $t('page.analytics.channelName'),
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
  <div v-if="hasData" class="relative h-full w-full">
    <EchartsUI ref="chartRef" height="100%" width="100%" />
    <div
      class="pointer-events-none absolute inset-x-0 top-[44%] flex -translate-y-1/2 flex-col items-center justify-center"
    >
      <span
        class="text-foreground font-mono text-2xl font-bold leading-none tabular-nums"
      >
        {{ total }}
      </span>
      <span class="text-muted-foreground mt-1 text-[11px]">{{ $t('page.analytics.totalEventsLabel') }}</span>
    </div>
  </div>
  <div v-else class="flex h-full items-center justify-center">
    <a-empty :description="$t('page.analytics.noChannelData')" />
  </div>
</template>
