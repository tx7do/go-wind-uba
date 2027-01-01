<script lang="ts" setup>
import type {
  aiservicev1_AiQueryHistoryItem,
  aiservicev1_AskAiQueryResponse,
} from '#/generated/api/admin/service/v1';

import { computed, nextTick, ref } from 'vue';

import { Page } from '@vben/common-ui';
import { ArrowRight, Eraser, Play, Zap } from 'lucide-vue-next';

import { message, Switch, Table } from 'ant-design-vue';

import { useAskAiQuery } from '#/api';
import { $t } from '#/locales';

defineOptions({ name: 'AiQuery' });

interface HistoryTurn {
  question: string;
  sql: string;
  resultSummary: string;
}

interface Round {
  question: string;
  resp?: aiservicev1_AskAiQueryResponse;
  loading: boolean;
}

const sampleQuestions = computed(() => [
  $t('page.ai.query.sample1'),
  $t('page.ai.query.sample2'),
  $t('page.ai.query.sample3'),
]);

const question = ref('');
const withAnswer = ref(true);
const running = ref(false);
const rounds = ref<Round[]>([]);
const history = ref<HistoryTurn[]>([]);
const bottomRef = ref<HTMLElement>();

const { mutateAsync: ask } = useAskAiQuery();

function scrollToBottom() {
  nextTick(() => {
    bottomRef.value?.scrollIntoView({ behavior: 'smooth' });
  });
}

function getColumns(resp?: aiservicev1_AskAiQueryResponse) {
  return (resp?.columns || []).map((name) => ({
    title: name,
    dataIndex: name,
    key: name,
    ellipsis: true,
  }));
}

function getRows(resp?: aiservicev1_AskAiQueryResponse) {
  const columns = resp?.columns || [];
  return (resp?.rows || []).map((row, index) => {
    const item: Record<string, any> = { __row: index };
    (row.values || []).forEach((value, i) => {
      item[columns[i] ?? String(i)] = value;
    });
    return item;
  });
}

async function run() {
  const q = question.value.trim();
  if (!q) {
    message.warning($t('page.ai.query.emptyQuestion'));
    return;
  }
  const round: Round = { question: q, loading: true };
  rounds.value.push(round);
  question.value = '';
  scrollToBottom();
  running.value = true;
  try {
    const historyItems: aiservicev1_AiQueryHistoryItem[] = history.value
      .slice(-5)
      .map((h) => ({
        question: h.question,
        sql: h.sql,
        resultSummary: h.resultSummary,
      }));
    const resp = await ask({
      question: q,
      lang: 'zh-CN',
      withAnswer: withAnswer.value,
      history: historyItems,
    });
    round.resp = resp;
    if (resp.errorMessage) {
      message.warning($t('page.ai.query.executeFailed'));
    }
    history.value.push({
      question: q,
      sql: resp.sql ?? '',
      resultSummary: (resp.rows || [])
        .slice(0, 3)
        .map((r) => (r.values || []).join(' | '))
        .join('；'),
    });
    if (history.value.length > 10) {
      history.value = history.value.slice(-10);
    }
  } catch (error: any) {
    round.resp = {
      errorMessage: error?.response?.data?.message || String(error),
    };
    message.error(error?.response?.data?.message || String(error));
  } finally {
    round.loading = false;
    running.value = false;
    scrollToBottom();
  }
}

function clearHistory() {
  history.value = [];
  rounds.value = [];
  question.value = '';
}
</script>

<template>
  <Page auto-content-height>
    <div class="flex h-full min-h-0 flex-col">
      <!-- 对话与结果滚动区 -->
      <div
        class="mx-auto flex min-h-0 w-full max-w-4xl flex-1 flex-col gap-4 overflow-y-auto px-2 pb-4 pt-2"
      >
        <!-- 空态：居中欢迎 + 示例问题卡片（对齐 go-wind-admin） -->
        <div
          v-if="rounds.length === 0"
          class="my-auto flex flex-col items-center gap-3 px-4 py-8 text-center"
        >
          <div
            class="mb-1 flex h-14 w-14 items-center justify-center rounded-2xl border border-blue-500/25 bg-blue-500/10"
          >
            <Zap class="h-6 w-6 text-blue-500 dark:text-blue-400" />
          </div>
          <div class="text-foreground text-lg font-semibold">
            {{ $t('menu.ai.query') }}
          </div>
          <div class="text-muted-foreground max-w-md text-xs leading-relaxed">
            {{ $t('page.ai.query.safetyNote') }}
          </div>
          <div
            class="mt-4 grid w-full max-w-2xl grid-cols-1 gap-2.5 sm:grid-cols-3"
          >
            <button
              v-for="sample in sampleQuestions"
              :key="sample"
              type="button"
              class="group flex cursor-pointer flex-col justify-between gap-2 rounded-xl border border-border bg-card p-3.5 text-left text-xs leading-relaxed text-foreground/85 transition-colors hover:border-blue-500/50 hover:bg-blue-500/5 dark:border-[#243247] dark:bg-[#0f172a]/70 dark:text-slate-200 dark:hover:bg-[#142038]"
              @click="question = sample"
            >
              <span>{{ sample }}</span>
              <span
                class="inline-flex items-center justify-end text-[11px] text-muted-foreground transition-colors group-hover:text-blue-400"
              >
                <ArrowRight class="h-3.5 w-3.5" />
              </span>
            </button>
          </div>
        </div>

        <!-- 多轮问答列表 -->
        <div v-else class="flex flex-col gap-4">
          <div v-for="(round, idx) in rounds" :key="idx" class="flex flex-col gap-3">
            <!-- 用户提问气泡 -->
            <div class="flex justify-end">
              <div
                class="max-w-[80%] whitespace-pre-wrap break-words rounded-xl rounded-tr-sm bg-primary px-4 py-2 text-sm text-primary-foreground"
              >
                {{ round.question }}
              </div>
            </div>

            <!-- 结果卡片 -->
            <div
              class="rounded-xl border border-border bg-card p-4 shadow-[0_1px_2px_rgba(0,0,0,0.04)] dark:border-[#243247] dark:bg-[#0f172a] dark:shadow-none"
            >
              <div
                v-if="round.loading"
                class="text-muted-foreground flex items-center gap-2 text-sm"
              >
                <span
                  class="inline-block h-2 w-2 animate-pulse rounded-full bg-primary"
                ></span>
                {{ $t('page.ai.query.ask') }}...
              </div>
              <template v-else-if="round.resp">
                <!-- 生成的 SQL -->
                <details v-if="round.resp.sql" class="mb-3" open>
                  <summary
                    class="text-muted-foreground cursor-pointer text-xs font-medium"
                  >
                    {{ $t('page.ai.query.sql') }}
                  </summary>
                  <pre
                    class="mt-2 overflow-x-auto rounded-lg border border-border bg-muted/50 p-3 font-mono text-xs leading-relaxed dark:border-[#243247] dark:bg-[#0b1220] dark:text-slate-200"
                  >{{ round.resp.sql }}</pre>
                </details>

                <!-- 错误信息 -->
                <div
                  v-if="round.resp.errorMessage"
                  class="mb-3 rounded-lg border border-red-500/30 bg-red-500/10 px-3 py-2 text-xs text-red-500"
                >
                  {{ round.resp.errorMessage }}
                </div>

                <!-- 自然语言结论 -->
                <div
                  v-if="round.resp.answer"
                  class="mb-3 rounded-xl border border-primary/20 bg-primary/5 p-3 text-sm leading-relaxed"
                >
                  <a-tag color="processing" class="mb-1.5">
                    {{ $t('page.ai.query.answer') }}
                  </a-tag>
                  <div class="whitespace-pre-wrap">{{ round.resp.answer }}</div>
                </div>

                <!-- 数据表 -->
                <div v-if="!round.resp.errorMessage && (round.resp.columns?.length ?? 0) > 0">
                  <div class="mb-2 flex items-center justify-between">
                    <span class="text-foreground text-xs font-semibold">
                      {{ $t('page.ai.query.result') }}
                    </span>
                    <span class="text-muted-foreground text-xs">
                      {{
                        $t('page.ai.query.rowCount', {
                          count: round.resp.rowCount ?? 0,
                        })
                      }}
                    </span>
                  </div>
                  <Table
                    :columns="getColumns(round.resp)"
                    :data-source="getRows(round.resp)"
                    :pagination="
                      (round.resp.rows?.length || 0) > 10
                        ? { pageSize: 10, showSizeChanger: false }
                        : false
                    "
                    :scroll="{ x: 'max-content' }"
                    row-key="__row"
                    size="small"
                  />
                </div>
              </template>
            </div>
          </div>
        </div>
        <div ref="bottomRef"></div>
      </div>

      <!-- 吸底输入区（对齐 go-wind-admin） -->
      <div
        class="-mx-4 -mb-4 shrink-0 border-t border-border bg-card/95 p-4 backdrop-blur dark:border-[#202c40] dark:bg-[#10192b]/95"
      >
        <div class="mx-auto flex max-w-4xl flex-col gap-2">
          <div class="flex items-center gap-2">
            <a-button
              v-if="rounds.length > 0"
              size="large"
              :disabled="running"
              :title="$t('page.ai.query.clear')"
              @click="clearHistory"
            >
              <template #icon>
                <Eraser class="h-4 w-4" />
              </template>
            </a-button>
            <a-input
              v-model:value="question"
              size="large"
              allow-clear
              :placeholder="$t('page.ai.query.placeholder')"
              class="flex-1"
              @keydown.enter.exact.prevent="run"
            />
            <a-button
              type="primary"
              size="large"
              :loading="running"
              @click="run"
            >
              <template #icon>
                <Play class="h-4 w-4" />
              </template>
              {{ $t('page.ai.query.ask') }}
            </a-button>
          </div>
          <div class="flex items-center justify-between text-xs text-muted-foreground">
            <label class="inline-flex cursor-pointer items-center gap-1.5">
              <Switch v-model:checked="withAnswer" size="small" />
              <span>{{ $t('page.ai.query.withAnswer') }}</span>
            </label>
            <span>{{ $t('page.ai.query.safetyNote') }}</span>
          </div>
        </div>
      </div>
    </div>
  </Page>
</template>
