<script lang="ts" setup>
import { computed } from 'vue';

import { useAntdDesignTokens } from '@vben/hooks';
import { preferences, usePreferences } from '@vben/preferences';

import { App, ConfigProvider, theme } from 'ant-design-vue';

import { antdLocale } from '#/locales';

defineOptions({ name: 'App' });

const { isDark } = usePreferences();
const { tokens } = useAntdDesignTokens();

const tokenTheme = computed(() => {
  const algorithm = isDark.value
    ? [theme.darkAlgorithm]
    : [theme.defaultAlgorithm];

  // antd 紧凑模式算法
  if (preferences.app.compact) {
    algorithm.push(theme.compactAlgorithm);
  }

  // 显式传 hex，避免 ant-design-vue 4.x tinycolor 解析 CSS 变量异常回退纯黑
  const baseToken = isDark.value
    ? {
        ...tokens,
        colorBgBase: '#111827',
        colorBgContainer: '#111827',
        colorBgElevated: '#161f30',
        colorBgLayout: '#0b0f19',
        colorBorder: '#263349',
        colorBorderSecondary: '#1e2a3f',
        colorTextBase: '#f8fafc',
      }
    : {
        ...tokens,
        colorBgBase: '#ffffff',
        colorBgContainer: '#ffffff',
        colorBgElevated: '#ffffff',
        colorBgLayout: '#f7f9fc',
        colorBorder: '#d9e2ec',
        colorBorderSecondary: '#e5eaf2',
        colorTextBase: '#1f2937',
      };

  return {
    algorithm,
    token: baseToken,
    components: {
      Drawer: {
        // 抽屉按 design-language.md §2.3 属 L1 表面（#111827），不是浮层（#161F30）
        colorBgElevated: baseToken.colorBgContainer,
      },
    },
  };
});
</script>

<template>
  <ConfigProvider :locale="antdLocale" :theme="tokenTheme">
    <App>
      <RouterView />
    </App>
  </ConfigProvider>
</template>

<style>
/* ========== 全站去灰提亮与冷海蓝暗黑主题令牌覆写（同步自 go-wind-admin design-language.md） ========== */
html:not(.dark) {
  /* §2.2 清透冷瓷白画布 #F7F9FC + 冷调微边 #E5EAF2 */
  --background-deep: 216 45.5% 97.8%;
  --border: 217 32% 92.4%;
}

/* §2.3 暗色冷海蓝分层：L0 #0B0F19 / L1 #111827 / 输入与浮层 #161F30 / 边 #263349 */
html.dark,
html.dark[data-theme='default'],
html.dark[data-theme='custom'] {
  --background-deep: 222.86 38.89% 7.06%;
  --background: 220.91 39.29% 10.98%;
  --card: 220.91 39.29% 10.98%;
  --sidebar: 220.91 39.29% 10.98%;
  --header: 220.91 39.29% 10.98%;
  --popover: 219.23 37.14% 13.73%;
  --foreground: 210 40% 98.04%;
  --card-foreground: 210 40% 98.04%;
  --popover-foreground: 210 40% 98.04%;
  --border: 215 25% 20%;
  --input: 218 32% 22%;
}

:root {
  /* §2.1 品牌渐变锚点（Vortex v3 标识与高亮） */
  --brand-grad-light: #70b3ff;
  --brand-grad-mid: #0d74f2;
  --brand-grad-deep: #005ac2;
  --brand-primary: hsl(var(--primary));

  /* §2.1 OKLCH 高饱和宝石深色锚点插值 */
  --gowind-primary-text: color-mix(in oklch, hsl(var(--primary)) 92%, #002b66);
  --gowind-success-text: color-mix(in oklch, hsl(var(--success)) 30%, #046c4e);
  --gowind-warning-text: color-mix(in oklch, hsl(var(--warning)) 20%, #a84900);
  --gowind-danger-text: color-mix(in oklch, hsl(var(--destructive)) 45%, #b80d34);
  --metric-blue: var(--gowind-primary-text);
}

html.dark {
  --gowind-primary-text: color-mix(in oklch, hsl(var(--primary)) 76%, #ffffff);
  --gowind-success-text: color-mix(in oklch, hsl(var(--success)) 92%, #ffffff);
  --gowind-warning-text: color-mix(in oklch, hsl(var(--warning)) 92%, #ffffff);
  --gowind-danger-text: color-mix(in oklch, hsl(var(--destructive)) 88%, #ffffff);
}

/* 枚举色相标签浅色前景去灰提亮 */
html:not(.dark) .ant-tag.ant-tag-gold {
  color: #a35e00 !important;
}
html:not(.dark) .ant-tag.ant-tag-green {
  color: #1d7a06 !important;
}
html:not(.dark) .ant-tag.ant-tag-cyan {
  color: #006d75 !important;
}
html:not(.dark) .ant-tag.ant-tag-orange {
  color: #ad4e00 !important;
}

/* 亮色模式：Segmented 轨道底色与描边 */
html:not(.dark) .ant-segmented {
  background-color: #eef2f6 !important;
  border: 1px solid #d9e2ec !important;
  border-radius: 8px !important;
  padding: 2px !important;
}
html:not(.dark) .ant-segmented .ant-segmented-item,
html:not(.dark) .ant-segmented .ant-segmented-thumb {
  border-radius: 6px !important;
}
html:not(.dark) .ant-segmented .ant-segmented-item {
  color: #475569 !important;
}
html:not(.dark) .ant-segmented .ant-segmented-item:hover:not(.ant-segmented-item-selected):not(.ant-segmented-item-disabled) {
  color: #0f172a !important;
}
html:not(.dark) .ant-segmented .ant-segmented-item-selected,
html:not(.dark) .ant-segmented .ant-segmented-thumb {
  background-color: #ffffff !important;
  color: #0f172a !important;
  box-shadow: 0 1px 2px rgba(15, 23, 42, 0.08), 0 0 0 1px rgba(15, 23, 42, 0.04) !important;
}

/* Chrome 页签去灰微光 */
html:not(.dark) .tabs-chrome .tabs-chrome__item.is-active .tabs-chrome__background-content {
  background-color: hsl(var(--primary) / 12%);
}
html:not(.dark) .tabs-chrome .tabs-chrome__item.is-active .tabs-chrome__background-before,
html:not(.dark) .tabs-chrome .tabs-chrome__item.is-active .tabs-chrome__background-after {
  fill: hsl(var(--primary) / 12%);
}
html:not(.dark)
  .tabs-chrome
  .tabs-chrome__item:not(.dragging):hover:not(.is-active)
  .tabs-chrome__background
  .tabs-chrome__background-content {
  background-color: hsl(var(--primary) / 6%);
}
html.dark .tabs-chrome .tabs-chrome__item.is-active .tabs-chrome__background-content {
  background-color: color-mix(in srgb, hsl(var(--primary)) 18%, #161f30);
}
html.dark .tabs-chrome .tabs-chrome__item.is-active .tabs-chrome__background-before,
html.dark .tabs-chrome .tabs-chrome__item.is-active .tabs-chrome__background-after {
  fill: color-mix(in srgb, hsl(var(--primary)) 18%, #161f30);
}

/* ========== Modal 全局结构与外观 ========== */
.ant-modal .ant-modal-container,
.ant-modal .ant-modal-content {
  border-radius: 12px !important;
  padding: 0 !important;
  overflow: hidden;
}
.ant-modal .ant-modal-header {
  margin-bottom: 0 !important;
  padding: 16px 24px !important;
  border-bottom: 1px solid hsl(var(--border));
}
.ant-modal .ant-modal-body {
  padding: 20px 24px !important;
}
.ant-modal .ant-modal-footer {
  margin-top: 0 !important;
  padding: 12px 24px !important;
  border-top: 1px solid hsl(var(--border));
}
.ant-modal .ant-modal-close {
  top: 12px !important;
  inset-inline-end: 14px !important;
  width: 32px !important;
  height: 32px !important;
  border-radius: 8px !important;
  outline: none !important;
  box-shadow: none !important;
}
.ant-modal .ant-modal-close:focus {
  outline: none !important;
  box-shadow: none !important;
}
.ant-modal .ant-modal-close:focus-visible {
  outline: 1px solid rgba(148, 163, 184, 0.35) !important;
  outline-offset: 0 !important;
}
html.dark .ant-modal .ant-modal-container,
html.dark .ant-modal .ant-modal-content {
  background-color: #111827 !important;
  border: 1px solid #263349 !important;
  box-shadow: 0 20px 50px rgba(0, 0, 0, 0.55) !important;
}
html.dark .ant-modal .ant-modal-header {
  background-color: #111827 !important;
  border-bottom-color: #263349 !important;
}
html.dark .ant-modal .ant-modal-footer {
  background-color: #111827 !important;
  border-top-color: #263349 !important;
}
html.dark .ant-modal .ant-modal-close {
  color: #94a3b8 !important;
}
html.dark .ant-modal .ant-modal-close:hover {
  background-color: rgba(148, 163, 184, 0.14) !important;
  color: #f8fafc !important;
}
html.dark .ant-modal .ant-table,
html.dark .ant-modal .ant-table-placeholder {
  background-color: #111827 !important;
}

/* 暗黑模式：Segmented 层次与选中态优化 */
html.dark .ant-segmented {
  background-color: #131c2e !important;
  border: 1px solid #263349 !important;
  border-radius: 8px !important;
  padding: 2px !important;
  box-shadow: inset 0 1px 2px rgba(0, 0, 0, 0.25) !important;
}
html.dark .ant-segmented .ant-segmented-item,
html.dark .ant-segmented .ant-segmented-thumb {
  border-radius: 6px !important;
}
html.dark .ant-segmented .ant-segmented-item {
  color: #94a3b8 !important;
}
html.dark .ant-segmented .ant-segmented-item:hover:not(.ant-segmented-item-selected):not(.ant-segmented-item-disabled) {
  color: #e2e8f0 !important;
}
html.dark .ant-segmented .ant-segmented-item-selected,
html.dark .ant-segmented .ant-segmented-thumb {
  background-color: #24344d !important;
  color: #f8fafc !important;
  box-shadow:
    0 1px 2px rgba(0, 0, 0, 0.35),
    inset 0 1px 0 rgba(255, 255, 255, 0.08) !important;
}

/* 表头权威档：暗色 #1F2937 / #F8FAFC；浅色清透冷白 #F4F7FB */
html.dark .ant-table-thead > tr > th {
  background-color: #1f2937;
  color: #f8fafc;
}
html:not(.dark) .ant-table-thead > tr > th {
  background-color: #f4f7fb;
}

/* 暗黑模式空态降噪 */
html.dark .ant-empty-description {
  color: #8b949e;
}
html.dark .ant-empty-image {
  opacity: 0.48;
  filter: saturate(0.6) brightness(0.82);
}

/* ========== §2.3 输入控件微浮起 ========== */
html.dark input.border-input:not([type='checkbox']):not([type='radio']),
html.dark textarea.border-input,
html.dark button.border-input[role='combobox'] {
  background-color: #161f30;
}
html.dark input.border-input:not([type='checkbox']):not([type='radio']):not(:focus):hover,
html.dark textarea.border-input:not(:focus):hover,
html.dark button.border-input[role='combobox']:not(:focus):hover {
  border-color: #3b4c66;
}
html.dark .border-input[aria-invalid='true'] {
  border-color: hsl(var(--destructive));
}

html.dark .ant-input-affix-wrapper:not(.ant-input-affix-wrapper-disabled):not(.ant-input-affix-wrapper-borderless),
html.dark .ant-input:not(.ant-input-affix-wrapper .ant-input):not(.ant-input-disabled):not(.ant-input-borderless),
html.dark .ant-input-number:not(.ant-input-number-disabled):not(.ant-input-number-borderless),
html.dark .ant-picker:not(.ant-picker-disabled):not(.ant-picker-borderless),
html.dark
  .ant-select:not(.ant-select-disabled):not(.ant-select-customize-input):not(.ant-select-borderless)
  .ant-select-selector {
  background-color: #161f30;
}

html.dark .ant-input-affix-wrapper > input.ant-input,
html.dark .ant-input-affix-wrapper > textarea.ant-input,
html.dark .ant-input-number-input,
html.dark .ant-picker-input > input {
  background-color: transparent !important;
  border: none !important;
  box-shadow: none !important;
  color: #f8fafc !important;
}

/* 暗黑模式全站 AntD 输入类文字、占位符、图标高对比度 */
html.dark .ant-input,
html.dark .ant-input-affix-wrapper,
html.dark .ant-input-number,
html.dark .ant-picker,
html.dark .ant-select-selection-item {
  color: #f8fafc !important;
}
html.dark .ant-input::placeholder,
html.dark .ant-input-affix-wrapper input::placeholder,
html.dark .ant-input-number-input::placeholder,
html.dark .ant-picker-input > input::placeholder,
html.dark .ant-select-selection-placeholder {
  color: #6b7f99 !important;
}
html.dark .ant-input-affix-wrapper .ant-input-clear-icon,
html.dark .ant-input-affix-wrapper .ant-input-password-icon,
html.dark .ant-select-arrow,
html.dark .ant-picker-suffix {
  color: #8b949e !important;
}

html.dark form label:not([class*='text-destructive']):not([class*='text-danger']),
html.dark .ant-form-item-label > label {
  color: #dce3ed;
}

html.dark .ant-input-affix-wrapper:not(.ant-input-affix-wrapper-disabled):not(.ant-input-affix-wrapper-focused):not(.ant-input-affix-wrapper-status-error):not(.ant-input-affix-wrapper-status-warning),
html.dark .ant-input:not(.ant-input-affix-wrapper .ant-input):not(.ant-input-disabled):not(:focus):not(.ant-input-status-error):not(.ant-input-status-warning),
html.dark .ant-input-number:not(.ant-input-number-disabled):not(.ant-input-number-focused):not(.ant-input-number-status-error):not(.ant-input-number-status-warning),
html.dark .ant-picker:not(.ant-picker-disabled):not(.ant-picker-focused):not(.ant-picker-status-error):not(.ant-picker-status-warning),
html.dark
  .ant-select:not(.ant-select-disabled):not(.ant-select-customize-input):not(.ant-select-focused):not(.ant-select-status-error):not(.ant-select-status-warning)
  .ant-select-selector {
  border-color: #263349;
}

html.dark .ant-input-affix-wrapper:not(.ant-input-affix-wrapper-disabled):not(.ant-input-affix-wrapper-focused):not(.ant-input-affix-wrapper-status-error):not(.ant-input-affix-wrapper-status-warning):hover,
html.dark .ant-input:not(.ant-input-affix-wrapper .ant-input):not(.ant-input-disabled):not(:focus):not(.ant-input-status-error):not(.ant-input-status-warning):hover,
html.dark .ant-input-number:not(.ant-input-number-disabled):not(.ant-input-number-focused):not(.ant-input-number-status-error):not(.ant-input-number-status-warning):hover,
html.dark .ant-picker:not(.ant-picker-disabled):not(.ant-picker-focused):not(.ant-picker-status-error):not(.ant-picker-status-warning):hover,
html.dark
  .ant-select:not(.ant-select-disabled):not(.ant-select-customize-input):not(.ant-select-focused):not(.ant-select-status-error):not(.ant-select-status-warning):hover
  .ant-select-selector {
  border-color: #3b4c66;
}

/* 暗黑模式复选框/树复选框 */
html.dark .ant-checkbox-inner,
html.dark .ant-tree-checkbox-inner {
  background-color: #161f30;
  border-color: #475569;
}
html.dark .ant-checkbox-wrapper:hover .ant-checkbox-inner,
html.dark .ant-checkbox:hover .ant-checkbox-inner,
html.dark .ant-tree-checkbox:hover .ant-tree-checkbox-inner {
  border-color: hsl(var(--primary));
}
html.dark .ant-checkbox-checked .ant-checkbox-inner,
html.dark .ant-tree-checkbox-checked .ant-tree-checkbox-inner {
  background-color: hsl(var(--primary));
  border-color: hsl(var(--primary));
}

/* 暗黑模式分段单选按钮 */
html.dark .ant-radio-button-wrapper:not(.ant-radio-button-wrapper-checked) {
  background-color: #161f30;
  border-color: #263349;
  color: #94a3b8;
}
html.dark .ant-radio-button-wrapper:not(.ant-radio-button-wrapper-checked):hover {
  color: #e2e8f0;
}

/* 暗黑模式富文本编辑器（TipTap） */
html.dark .tiptap-editor-wrapper.tiptap-editor-dark {
  --tte-bg-primary: #0f172a !important;
  --tte-bg-secondary: #161f30 !important;
  --tte-bg-tertiary: #1e293b !important;
  --tte-toolbar-bg: #161f30 !important;
  --tte-statusbar-bg: #161f30 !important;
  --tte-border-primary: #263349 !important;
  --tte-border-secondary: #1e293b !important;
  --tte-toolbar-btn-hover: #223047 !important;
}
html.dark .tiptap-editor-dark .toolbar-color-picker {
  background-color: #161f30 !important;
  border: 1px solid #334155 !important;
  border-radius: 4px !important;
  padding: 2px !important;
  appearance: none;
  -webkit-appearance: none;
}
html.dark .tiptap-editor-dark .toolbar-color-picker:hover {
  border-color: hsl(var(--primary)) !important;
}
html.dark .tiptap-editor-dark .toolbar-color-picker::-webkit-color-swatch-wrapper {
  padding: 0;
}
html.dark .tiptap-editor-dark .toolbar-color-picker::-webkit-color-swatch {
  border: 1px solid rgba(255, 255, 255, 0.12);
  border-radius: 2px;
}

/* ========== 暗黑模式：Monaco 代码编辑器冷海蓝主题覆写 ========== */
html.dark .monaco-editor,
html.dark .monaco-editor-background,
html.dark .monaco-editor .inputarea.ime-input,
html.dark .monaco-editor .margin,
html.dark .monaco-editor .minimap,
html.dark .monaco-editor .minimap-shadow-visible {
  background-color: #111827 !important;
  --vscode-editor-background: #111827 !important;
  --vscode-editorGutter-background: #111827 !important;
}
html.dark .monaco-editor .margin {
  border-right: 1px solid #1e2a3f;
}
html.dark .monaco-editor .view-overlays .current-line {
  background-color: rgba(59, 130, 246, 0.08) !important;
  border-color: rgba(59, 130, 246, 0.14) !important;
}
html.dark .monaco-editor .margin-view-overlays .current-line-margin {
  background-color: rgba(59, 130, 246, 0.1) !important;
  border: none !important;
}
html.dark .monaco-editor .line-numbers {
  color: #64748b !important;
}
html.dark .monaco-editor .line-numbers.active-line-number {
  color: #cbd5e1 !important;
}
html.dark .monaco-scrollable-element > .scrollbar > .slider {
  background: rgba(148, 163, 184, 0.25) !important;
  border-radius: 9999px !important;
}
html.dark .monaco-scrollable-element > .scrollbar > .slider:hover {
  background: rgba(148, 163, 184, 0.45) !important;
}
html.dark .monaco-editor .decorationsOverviewRuler,
html.dark .monaco-editor .overview-ruler {
  background-color: transparent !important;
}

/* 暗黑模式 Popover：统一冷海蓝表面 + 细边框 + 同色箭头 */
html.dark .ant-popover .ant-popover-inner {
  background-color: #111827 !important;
  border: 1px solid #263349 !important;
  box-shadow: 0 12px 32px rgba(0, 0, 0, 0.45) !important;
}
html.dark .ant-popover .ant-popover-arrow::before,
html.dark .ant-popover .ant-popover-arrow::after {
  background-color: #111827 !important;
}
html.dark .ant-popover .ant-popover-title {
  color: #f8fafc !important;
  border-bottom-color: #1e2a3f !important;
}

/* 暗黑模式 Notification / Message：静态调用脱离 ConfigProvider 时默认文字为黑，
   此处统一冷海蓝表面 + 细边框 + 高对比浅色文字 */
html.dark .ant-notification .ant-notification-notice {
  background-color: #161f30 !important;
  border: 1px solid #263349 !important;
  box-shadow: 0 12px 32px rgba(0, 0, 0, 0.5) !important;
}
html.dark .ant-notification .ant-notification-notice-message {
  color: #f8fafc !important;
}
html.dark .ant-notification .ant-notification-notice-description {
  color: #cbd5e1 !important;
}
html.dark .ant-notification .ant-notification-notice-close {
  color: #94a3b8 !important;
}
html.dark .ant-notification .ant-notification-notice-close:hover {
  color: #f8fafc !important;
  background-color: rgba(148, 163, 184, 0.14) !important;
}
html.dark .ant-message .ant-message-notice-content {
  background-color: #161f30 !important;
  border: 1px solid #263349 !important;
  color: #f8fafc !important;
  box-shadow: 0 12px 32px rgba(0, 0, 0, 0.5) !important;
}

/* 暗黑模式默认按钮高对比度 */
html.dark .ant-btn-default {
  background-color: #161f30;
  border-color: #263349;
  color: #e2e8f0;
}
html.dark .ant-btn-default:not(:disabled):hover {
  background-color: #1d2a40;
  border-color: #3b4c66;
  color: #f8fafc;
}

/* 暗黑模式 Drawer / Card / Dropdown / Select 浮层 / vxe-table 统一冷海蓝表面 */
html.dark .ant-drawer .ant-drawer-content {
  background-color: #111827 !important;
  color: #f8fafc !important;
}
html.dark .ant-drawer .ant-drawer-header,
html.dark .ant-drawer .ant-drawer-footer {
  border-color: #263349 !important;
}
html.dark .ant-drawer .ant-drawer-title {
  color: #f8fafc !important;
}
html.dark .ant-drawer .ant-drawer-close {
  color: #94a3b8 !important;
}
html.dark .ant-drawer .ant-drawer-close:hover {
  color: #f8fafc !important;
}

html.dark .ant-select-dropdown,
html.dark .ant-picker-dropdown .ant-picker-panel-container,
html.dark .ant-dropdown .ant-dropdown-menu {
  background-color: #161f30 !important;
  border: 1px solid #263349 !important;
  box-shadow: 0 12px 32px rgba(0, 0, 0, 0.48) !important;
}

html.dark .ant-card {
  background-color: #111827;
  border-color: #1e2a3f;
}

html.dark .vxe-table--render-default,
html.dark .vxe-grid {
  --vxe-ui-table-background-color: #111827;
  --vxe-ui-table-header-background-color: #162032;
  --vxe-ui-table-header-font-color: #cbd5e1;
  --vxe-ui-table-body-background-color: #111827;
  --vxe-ui-table-body-font-color: #e2e8f0;
  --vxe-ui-table-border-color: #1e2a3f;
  --vxe-ui-table-row-hover-background-color: #1a263b;
  --vxe-ui-table-row-striped-background-color: #141c2e;
  --vxe-ui-font-color: #e2e8f0;
  --vxe-ui-layout-background-color: #111827;
  --vxe-ui-table-column-hover-background-color: #1a263b;
}
html.dark .vxe-table--header-wrapper,
html.dark .vxe-header--column {
  background-color: #162032 !important;
  color: #cbd5e1 !important;
}
html.dark .vxe-table--body-wrapper,
html.dark .vxe-body--row,
html.dark .vxe-body--column {
  background-color: #111827;
  color: #e2e8f0;
}
html.dark .vxe-body--row.row--hover,
html.dark .vxe-body--row.row--hover .vxe-body--column {
  background-color: #1a263b !important;
}
html.dark .vxe-table--border-line,
html.dark .vxe-header--column,
html.dark .vxe-body--column {
  border-color: #1e2a3f !important;
}
html.dark .vxe-table--empty-content {
  color: #8b949e !important;
}
html:not(.dark) .vxe-table--header-wrapper,
html:not(.dark) .vxe-header--column {
  background-color: #f4f7fb !important;
}

@media (prefers-reduced-motion: reduce) {
  *,
  *::before,
  *::after {
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
    transition-duration: 0.01ms !important;
    scroll-behavior: auto !important;
  }
}
</style>
