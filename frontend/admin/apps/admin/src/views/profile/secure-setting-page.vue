<script lang="ts" setup>
import { computed } from 'vue';

import { Page } from '@vben/common-ui';

import { List } from 'ant-design-vue';

import { $t } from '#/locales';

const ListItem = List.Item;
const ListItemMeta = List.Item.Meta;

const secureSettingList = computed(() => [
  {
    key: '1',
    title: $t('page.user.profile.security.passwordTitle'),
    description: $t('page.user.profile.security.passwordDesc'),
    extra: $t('page.user.profile.security.actionModify'),
  },
  {
    key: '2',
    title: $t('page.user.profile.security.phoneTitle'),
    description: $t('page.user.profile.security.phoneDesc'),
    extra: $t('page.user.profile.security.actionModify'),
  },
  {
    key: '3',
    title: $t('page.user.profile.security.questionTitle'),
    description: $t('page.user.profile.security.questionDesc'),
    extra: $t('page.user.profile.security.actionModify'),
  },
  {
    key: '4',
    title: $t('page.user.profile.security.emailTitle'),
    description: $t('page.user.profile.security.emailDesc'),
    extra: $t('page.user.profile.security.actionModify'),
  },
  {
    key: '5',
    title: $t('page.user.profile.security.mfaTitle'),
    description: $t('page.user.profile.security.mfaDesc'),
    extra: $t('page.user.profile.security.actionModify'),
  },
]);
</script>

<template>
  <Page :title="$t('page.user.profile.tab.securitySettings')">
    <List>
      <template v-for="item in secureSettingList" :key="item.key">
        <ListItem>
          <ListItemMeta>
            <template #title>
              {{ item.title }}
              <div class="extra" v-if="item.extra">
                {{ item.extra }}
              </div>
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
.extra {
  float: right;
  margin-top: 10px;
  margin-right: 30px;
  font-weight: normal;
  color: #1890ff;
  cursor: pointer;
}
</style>
