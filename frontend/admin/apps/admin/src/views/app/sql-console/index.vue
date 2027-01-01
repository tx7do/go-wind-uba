<script lang="ts" setup>
import type { ubaservicev1_ExecuteSqlQueryResponse } from '#/generated/api/admin/service/v1';

import * as monaco from 'monaco-editor';
import { computed, ref } from 'vue';

import { Page } from '@vben/common-ui';
import { LucidePlay, LucideTable2 } from '@vben/icons';

import { Card, message } from 'ant-design-vue';

import { CodeEditor } from '#/adapter/component/Editor';
import { fetchExecuteSqlQuery } from '#/api';
import { $t } from '#/locales';
import { exportCsv } from '#/utils/csv-export';

const query = ref(
  "SELECT event_name, COUNT(*) AS cnt, COUNT(DISTINCT user_id) AS users\nFROM events_fact\nGROUP BY event_name\nORDER BY cnt DESC\nLIMIT 50",
);
const maxRows = ref<number>(200);
const running = ref(false);
const result = ref<ubaservicev1_ExecuteSqlQueryResponse>();

const editorRef = ref<InstanceType<typeof CodeEditor>>();

const tableColumns = computed(() =>
  (result.value?.columns || []).map((name) => ({
    field: name,
    minWidth: 120,
    title: name,
  })),
);

const tableData = computed(() => {
  const columns = result.value?.columns || [];
  return (result.value?.rows || []).map((row, index) => {
    const item: Record<string, any> = { __row: index };
    (row.values || []).forEach((value, i) => {
      item[columns[i] ?? String(i)] = value;
    });
    return item;
  });
});

async function run() {
  if (!query.value.trim()) {
    message.warning($t('page.sqlConsole.emptyQuery'));
    return;
  }
  running.value = true;
  try {
    result.value = await fetchExecuteSqlQuery({
      query: query.value,
      maxRows: maxRows.value,
    } as any);
  } catch (error: any) {
    result.value = undefined;
    message.error(error?.response?.data?.message || String(error));
  } finally {
    running.value = false;
  }
}

// 编辑器内 Ctrl/Cmd+Enter 执行（编辑器聚焦时不走 window 级快捷键）
function onEditorReady() {
  editorRef.value
    ?.getEditorInstance()
    ?.addCommand(monaco.KeyMod.CtrlCmd | monaco.KeyCode.Enter, () => {
      void run();
    });
}

function handleExport() {
  const resp = result.value;
  if (!resp) return;
  exportCsv(
    'sql-query',
    resp.columns || [],
    (resp.rows || []).map((row) =>
      (row.values || []).map(
        (value) =>
          typeof value === 'string' || typeof value === 'number'
            ? value
            : JSON.stringify(value ?? null),
      ),
    ),
  );
}
</script>

<template>
  <Page auto-content-height>
    <Card size="small" class="mb-4">
      <CodeEditor
        ref="editorRef"
        v-model="query"
        :auto-detect-language="false"
        :height="260"
        :options="{ language: 'sql', minimap: false, tabSize: 2 }"
        :placeholder="$t('page.sqlConsole.placeholder')"
        @ready="onEditorReady"
      />
      <div class="mt-3 flex flex-wrap items-center gap-3">
        <a-button type="primary" :loading="running" @click="run">
          <template #icon>
            <LucidePlay />
          </template>
          {{ $t('page.sqlConsole.run') }}
          <span class="ml-1 text-xs opacity-60">(Ctrl+Enter)</span>
        </a-button>
        <span class="text-muted-foreground text-sm">
          {{ $t('page.sqlConsole.maxRows') }}
        </span>
        <a-select v-model:value="maxRows" style="width: 120px">
          <a-select-option :value="200">200</a-select-option>
          <a-select-option :value="500">500</a-select-option>
          <a-select-option :value="1000">1000</a-select-option>
        </a-select>
        <span class="text-muted-foreground text-xs">
          {{ $t('page.sqlConsole.readOnlyHint') }}
        </span>
      </div>
    </Card>

    <Card size="small">
      <template #title>
        <div class="flex items-center gap-2">
          <LucideTable2 />
          {{ $t('page.sqlConsole.results') }}
          <template v-if="result">
            <a-tag>
              {{ result.rowCount }} {{ $t('page.sqlConsole.rowsUnit') }}
            </a-tag>
            <a-tag v-if="result.truncated" color="orange">
              {{ $t('page.sqlConsole.truncated') }}
            </a-tag>
            <a-tag>{{ result.durationMs }} ms</a-tag>
          </template>
        </div>
      </template>
      <template #extra>
        <a-button
          v-if="result"
          size="small"
          @click="handleExport"
        >
          {{ $t('page.analytics.exportCsv') }}
        </a-button>
      </template>
      <vxe-grid
        v-if="result"
        :column-config="{ resizable: true }"
        :columns="tableColumns"
        :data="tableData"
        :max-height="460"
        :row-config="{ keyField: '__row' }"
        border="inner"
        round
        show-overflow
        size="small"
      />
      <a-empty v-else :description="$t('page.sqlConsole.emptyResult')" />
    </Card>
  </Page>
</template>

<style scoped></style>
