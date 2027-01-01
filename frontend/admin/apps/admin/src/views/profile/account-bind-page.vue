<script lang="ts" setup>
import { computed } from 'vue';

import { Page } from '@vben/common-ui';
import { IconifyIcon } from '@vben/icons';

import { List } from 'ant-design-vue';

import { $t } from '#/locales';

const ListItem = List.Item;
const ListItemMeta = List.Item.Meta;

interface AccountBindItem {
  key: string; // 唯一标识（建议用平台标识符）
  title: string;
  description: string; // 动态生成建议：根据 status + boundTime + isPrimary
  extra: string; // 按钮文案（绑定/解绑/管理）
  avatar: string; // Iconify 格式图标
  color: string; // 品牌主色（用于图标/边框）
  status: 'bound' | 'pending' | 'unbound'; // 核心状态
  boundTime?: string; // ISO 8601 格式，如 '2024-01-15T08:30:00Z'
  isPrimary?: boolean; // 是否主账号（仅 status='bound' 时有效）
  disabled?: boolean; // 按钮是否禁用（如主账号不可解绑）
  platform?: string; // 平台英文标识（便于后端识别）
  required?: boolean; // 是否必填项（如手机号/邮箱）
}

const accountBindList = computed<AccountBindItem[]>(() => [
  // ========== 核心绑定项（必填）==========
  {
    key: 'email',
    title: $t('page.user.profile.bind.emailTitle'),
    description: $t('page.user.profile.bind.emailDesc'),
    extra: $t('page.user.profile.bind.actionModify'),
    avatar: 'ri:mail-fill',
    color: '#5470c6',
    status: 'bound',
    boundTime: '2023-09-01T10:00:00Z',
    isPrimary: true,
    required: true,
    platform: 'email',
  },
  {
    key: 'phone',
    title: $t('page.user.profile.bind.phoneTitle'),
    description: $t('page.user.profile.bind.phoneDesc'),
    extra: $t('page.user.profile.bind.actionModify'),
    avatar: 'ri:smartphone-fill',
    color: '#722ed1',
    status: 'bound',
    boundTime: '2023-09-01T10:05:00Z',
    isPrimary: true,
    required: true,
    platform: 'phone',
  },

  // ========== 第三方账号绑定 ==========
  {
    key: 'github',
    title: $t('page.user.profile.bind.githubTitle'),
    description: $t('page.user.profile.bind.githubDesc'),
    extra: $t('page.user.profile.bind.actionManage'),
    avatar: 'fa-brands:github',
    color: '#333',
    status: 'bound',
    boundTime: '2023-10-15T09:20:00Z',
    isPrimary: true,
    disabled: true,
    platform: 'github',
  },
  {
    key: 'wechat',
    title: $t('page.user.profile.bind.wechatTitle'),
    description: $t('page.user.profile.bind.wechatDesc'),
    extra: $t('page.user.profile.bind.actionUnbind'),
    avatar: 'ri:wechat-fill',
    color: '#2dc26b',
    status: 'bound',
    boundTime: '2024-01-20T14:35:00Z',
    isPrimary: false,
    platform: 'wechat',
  },
  {
    key: 'weibo',
    title: $t('page.user.profile.bind.weiboTitle'),
    description: $t('page.user.profile.bind.weiboDesc'),
    extra: $t('page.user.profile.bind.actionBindNow'),
    avatar: 'ri:weibo-fill',
    color: '#e6162d',
    status: 'unbound',
    platform: 'weibo',
  },
  {
    key: 'dingtalk',
    title: $t('page.user.profile.bind.dingtalkTitle'),
    description: $t('page.user.profile.bind.dingtalkDesc'),
    extra: $t('page.user.profile.bind.actionBind'),
    avatar: 'ri:dingding-fill',
    color: '#2eabff',
    status: 'unbound',
    platform: 'dingtalk',
  },

  // ========== 其他平台 ==========
  {
    key: 'qq',
    title: $t('page.user.profile.bind.qqTitle'),
    description: $t('page.user.profile.bind.qqDesc'),
    extra: $t('page.user.profile.bind.actionBind'),
    avatar: 'ri:qq-fill',
    color: '#12b7f5',
    status: 'unbound',
    platform: 'qq',
  },
  {
    key: 'alipay',
    title: $t('page.user.profile.bind.alipayTitle'),
    description: $t('page.user.profile.bind.alipayDesc'),
    extra: $t('page.user.profile.bind.actionBind'),
    avatar: 'ri:alipay-fill',
    color: '#1677ff',
    status: 'unbound',
    platform: 'alipay',
  },
  {
    key: 'google',
    title: $t('page.user.profile.bind.googleTitle'),
    description: $t('page.user.profile.bind.googleDesc'),
    extra: $t('page.user.profile.bind.actionBind'),
    avatar: 'ri:google-fill',
    color: '#4285f4',
    status: 'unbound',
    platform: 'google',
  },
  {
    key: 'apple',
    title: $t('page.user.profile.bind.appleTitle'),
    description: $t('page.user.profile.bind.appleDesc'),
    extra: $t('page.user.profile.bind.actionBind'),
    avatar: 'ri:apple-fill',
    color: '#000',
    status: 'unbound',
    platform: 'apple',
  },

  // ========== 特殊状态示例 ==========
  {
    key: 'twitter',
    title: $t('page.user.profile.bind.twitterTitle'),
    description: $t('page.user.profile.bind.twitterDesc'),
    extra: $t('page.user.profile.bind.actionPending'),
    avatar: 'ri:twitter-fill',
    color: '#1da1f2',
    status: 'pending',
    disabled: true,
    platform: 'twitter',
  },
]);
</script>

<template>
  <Page :title="$t('page.user.profile.tab.accountBind')">
    <List>
      <template v-for="item in accountBindList" :key="item.key">
        <ListItem>
          <ListItemMeta>
            <template #avatar>
              <IconifyIcon
                v-if="item.avatar"
                class="avatar"
                :icon="item.avatar"
                :color="item.color"
              />
            </template>
            <template #title>
              {{ item.title }}
              <a-button
                type="link"
                size="small"
                v-if="item.extra"
                class="extra"
              >
                {{ item.extra }}
              </a-button>
            </template>
            <template #description>
              <div>{{ item.description }}</div>
            </template>
          </ListItemMeta>
        </ListItem>
      </template>
    </List>
  </Page>
</template>

<style lang="less" scoped>
.avatar {
  font-size: 40px !important;
}

.extra {
  float: right;
  margin-top: 10px;
  margin-right: 30px;
  cursor: pointer;
}
</style>
