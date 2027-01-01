<script lang="ts" setup>
import { computed } from 'vue';

import { Page } from '@vben/common-ui';

import { List, Switch } from 'ant-design-vue';

import { $t } from '#/locales';

const ListItem = List.Item;
const ListItemMeta = List.Item.Meta;

const msgNotifyList = computed(() => [
  {
    key: '1',
    title: $t('page.user.profile.notify.userMessageTitle'),
    description: $t('page.user.profile.notify.userMessageDesc'),
  },
  {
    key: '2',
    title: $t('page.user.profile.notify.systemMessageTitle'),
    description: $t('page.user.profile.notify.systemMessageDesc'),
  },
  {
    key: '3',
    title: $t('page.user.profile.notify.todoTaskTitle'),
    description: $t('page.user.profile.notify.todoTaskDesc'),
  },
]);
</script>

<template>
  <Page :title="$t('page.user.profile.tab.notification')">
    <List>
      <template v-for="item in msgNotifyList" :key="item.key">
        <ListItem>
          <ListItemMeta>
            <template #title>
              {{ item.title }}
              <Switch
                class="extra"
                :checked-children="$t('page.user.profile.notify.switchOn')"
                :un-checked-children="$t('page.user.profile.notify.switchOff')"
                default-checked
              />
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
}
</style>
