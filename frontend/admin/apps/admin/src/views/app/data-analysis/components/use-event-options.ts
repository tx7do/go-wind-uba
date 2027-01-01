import { computed, onMounted, ref } from 'vue';

import { fetchGroupBy, lastDaysRange } from '#/api';
import { useListEventSchemas } from '#/api/composables/event-schema';
import { PaginationQuery } from '#/transport/rest';

export interface EventOption {
  count?: number;
  displayName?: string;
  label: string;
  value: string;
}

/**
 * 合并两路事件数据源（引擎无关，同时兼容 Doris / ClickHouse）：
 * 1) 业务库 uba_event_schemas（提供中文显示名）
 * 2) OLAP 实际已上报事件（通过统一 GroupBy API 拉取近 90 天 event_name 聚合）
 */
export function useEventOptions() {
  const schemaResp = useListEventSchemas(
    new PaginationQuery({ paging: { page: 1, pageSize: 1000 } }),
  );
  const reportedEvents = ref<Map<string, number>>(new Map());

  async function loadReportedEvents() {
    try {
      const resp = await fetchGroupBy({
        dimension: 'event_name',
        metric: 'COUNT',
        timeRange: lastDaysRange(90),
        topN: 200,
      });
      const map = new Map<string, number>();
      for (const b of resp?.buckets ?? []) {
        const name = (b.label || '').trim();
        if (name) {
          map.set(name, Number(b.value ?? 0));
        }
      }
      reportedEvents.value = map;
    } catch {
      // 拉取失败时静默降级，保留事件 Schema 列表
    }
  }

  onMounted(() => {
    void loadReportedEvents();
  });

  const eventOptions = computed<EventOption[]>(() => {
    const merged = new Map<string, EventOption>();

    const schemas = schemaResp.data?.value?.items ?? [];
    for (const s of schemas) {
      if (s.status !== 'ENABLED' && s.status !== undefined) continue;
      const name = (s.eventName || '').trim();
      if (!name) continue;
      const displayName = s.displayName || undefined;
      merged.set(name, {
        displayName,
        label: displayName ? `${name} (${displayName})` : name,
        value: name,
      });
    }

    for (const [name, count] of reportedEvents.value.entries()) {
      const existing = merged.get(name);
      if (existing) {
        existing.count = count;
        existing.label = existing.displayName
          ? `${name} (${existing.displayName}) · ${count}`
          : `${name} · ${count}`;
      } else {
        merged.set(name, {
          count,
          label: `${name} · ${count}`,
          value: name,
        });
      }
    }

    return [...merged.values()].sort((a, b) => {
      const ca = a.count ?? -1;
      const cb = b.count ?? -1;
      if (ca !== cb) return cb - ca;
      return a.value.localeCompare(b.value);
    });
  });

  return {
    eventOptions,
    refreshEventOptions: loadReportedEvents,
  };
}
