<script lang="ts" setup>
import type { VbenFormSchema } from '@vben/common-ui';

import { computed, h, onMounted, ref } from 'vue';

import { AuthenticationLogin, z } from '@vben/common-ui';
import { $t } from '@vben/locales';

import {
  fetchCapabilities,
  fetchGenerateCaptcha,
  ssoAuthorize,
} from '#/api/composables';
import { useAuthStore } from '#/stores';

defineOptions({ name: 'Login' });

const authStore = useAuthStore();
const authLoginRef = ref<InstanceType<typeof AuthenticationLogin>>();

// 登录模式：默认平台登录（避免选填租户框干扰心智与浏览器自动填充）
const loginMode = ref<'platform' | 'tenant'>('platform');

function handleModeChange(mode: 'platform' | 'tenant') {
  if (loginMode.value === mode) return;
  loginMode.value = mode;
}

// 渐进式验证码：初始不显示，后端连续失败达阈值返回 CAPTCHA_REQUIRED 后自动亮出。
const captchaRequired = ref(false);
const captchaId = ref('');
const captchaImage = ref('');
const captchaLoading = ref(false);

/** 企业单点登录是否可用(仅企业构建且 license 授权 sso 能力时为真)。 */
const ssoEnabled = ref(false);
const ssoJumping = ref(false);

async function refreshCaptcha() {
  captchaLoading.value = true;
  try {
    const resp = await fetchGenerateCaptcha();
    captchaId.value = resp.captchaId ?? '';
    captchaImage.value = resp.imageBase64 ?? '';
  } catch (error) {
    console.error('Failed to refresh captcha:', error);
  } finally {
    captchaLoading.value = false;
  }
}

onMounted(async () => {
  // 切换为垂直表单布局：标签紧贴输入框上方（对齐 go-wind-admin）。
  authLoginRef.value?.getFormApi()?.setState({ layout: 'vertical' });
  try {
    const capabilities = await fetchCapabilities();
    ssoEnabled.value = capabilities.includes('sso');
  } catch {
    ssoEnabled.value = false;
  }
});

async function onSsoLogin() {
  if (ssoJumping.value) return;
  ssoJumping.value = true;
  try {
    const resp = await ssoAuthorize();
    if (resp?.authorize_url) {
      window.location.href = resp.authorize_url;
    }
  } finally {
    ssoJumping.value = false;
  }
}

const renderCaptchaImage = () =>
  h(
    'div',
    {
      role: 'button',
      tabindex: 0,
      'aria-label': $t('authentication.captchaRefresh'),
      title: $t('authentication.captchaRefresh'),
      onClick: () => {
        if (!captchaLoading.value) refreshCaptcha();
      },
      onKeydown: (e: KeyboardEvent) => {
        if (e.key === 'Enter' || e.key === ' ') {
          e.preventDefault();
          if (!captchaLoading.value) refreshCaptcha();
        }
      },
      style: {
        height: '36px',
        width: '110px',
        flexShrink: '0',
        cursor: 'pointer',
        borderRadius: '8px',
        overflow: 'hidden',
        border: '1px solid hsl(var(--border))',
        background: 'hsl(var(--input))',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
      },
    },
    captchaImage.value
      ? [
          h('img', {
            src: captchaImage.value,
            alt: 'captcha',
            style: {
              height: '100%',
              width: '100%',
              objectFit: 'cover',
            },
          }),
        ]
      : [
          h(
            'span',
            { style: { color: 'hsl(var(--muted-foreground))', fontSize: '12px' } },
            captchaLoading.value ? '...' : $t('authentication.captchaRefresh'),
          ),
        ],
  );

const formSchema = computed((): VbenFormSchema[] => {
  return [
    ...(loginMode.value === 'tenant'
      ? [
          {
            component: 'VbenInput',
            componentProps: {
              placeholder: $t('authentication.tenantCodePlaceholder'),
              autocomplete: 'organization',
              class: 'h-11 rounded-lg',
            },
            fieldName: 'tenant_code',
            hideLabel: false,
            label: $t('authentication.tenantCode'),
            rules: z
              .string()
              .min(1, { message: $t('authentication.tenantCodeRequired') }),
          },
        ]
      : []),
    {
      component: 'VbenInput',
      componentProps: {
        placeholder: $t('authentication.usernameTip'),
        autocomplete: 'username',
        class: 'h-11 rounded-lg',
      },
      fieldName: 'username',
      hideLabel: false,
      label: $t('authentication.usernameLabel'),
      rules: z.string().min(1, { message: $t('authentication.usernameTip') }),
    },
    {
      component: 'VbenInputPassword',
      componentProps: {
        placeholder: $t('authentication.password'),
        autocomplete: 'current-password',
        class: 'h-11 rounded-lg',
      },
      fieldName: 'password',
      hideLabel: false,
      label: $t('authentication.password'),
      rules: z.string().min(1, { message: $t('authentication.passwordTip') }),
    },
    ...(captchaRequired.value
      ? [
          {
            component: 'VbenInput',
            componentProps: {
              placeholder: $t('authentication.captchaTip'),
              autocomplete: 'off',
              class: 'h-11 w-auto flex-1 min-w-0 rounded-lg',
            },
            fieldName: 'captchaValue',
            hideLabel: false,
            label: $t('authentication.captcha'),
            rules: z
              .string()
              .min(1, { message: $t('authentication.captchaTip') }),
            suffix: renderCaptchaImage,
          },
        ]
      : []),
  ];
});

async function handleSubmit(values: Record<string, any>) {
  const result = await authStore.authLogin({
    ...values,
    tenant_code:
      loginMode.value === 'tenant' ? values.tenant_code?.trim() : undefined,
    captchaId: captchaRequired.value ? captchaId.value : undefined,
  });
  if (result?.captchaRequired) {
    captchaRequired.value = true;
    await refreshCaptcha();
    return;
  }
  if (!result?.userInfo && captchaRequired.value) {
    await refreshCaptcha();
  }
}
</script>

<template>
  <!-- 完全对齐 go-wind-admin：标题、模式切换与表单统一收进 24px 圆角冷海蓝认证大面板 -->
  <div>
    <div
      class="login-card rounded-3xl border border-[#e5eaf2] bg-white p-8 sm:p-9 shadow-[0_8px_30px_rgba(15,23,42,0.06)] dark:border-[#1e2d45] dark:bg-[#0f1726] dark:shadow-[0_24px_64px_rgba(0,0,0,0.6),inset_0_1px_0_rgba(255,255,255,0.05)]"
    >
      <div class="mb-6">
        <h2
          class="text-foreground mb-1.5 text-[28px] font-bold leading-tight tracking-[-0.4px]"
        >
          {{ $t('authentication.welcomeBack') }}
        </h2>
        <p class="text-[14px] leading-relaxed text-[#64748b] dark:text-[#8697af]">
          {{ $t('authentication.loginSubtitle') }}
        </p>
      </div>

      <!-- 平台登录 / 租户登录 分段切换（去双线框：深凹槽无边 + 单层通透白α微边滑块） -->
      <div
        class="login-mode-switch mb-6 grid grid-cols-2 rounded-[10px] border border-[#e5eaf2] bg-[#f1f5f9] p-[3px] dark:border-transparent dark:bg-[#0b1220]"
        role="tablist"
      >
        <button
          type="button"
          role="tab"
          :aria-selected="loginMode === 'platform'"
          :class="
            loginMode === 'platform'
              ? 'is-active border border-[#e2e8f0] bg-white text-[#0f172a] shadow-[0_1px_2px_rgba(15,23,42,0.06)] dark:border-white/10 dark:text-[#f8fafc]'
              : 'border border-transparent bg-transparent text-[#64748b] hover:text-[#0f172a] dark:text-[#7c8ea8] dark:hover:text-[#cbd5e1]'
          "
          class="min-h-[34px] cursor-pointer rounded-[7px] text-[13px] font-medium leading-[32px] transition-all duration-150"
          @click="handleModeChange('platform')"
        >
          {{ $t('authentication.platformLogin') }}
        </button>
        <button
          type="button"
          role="tab"
          :aria-selected="loginMode === 'tenant'"
          :class="
            loginMode === 'tenant'
              ? 'is-active border border-[#e2e8f0] bg-white text-[#0f172a] shadow-[0_1px_2px_rgba(15,23,42,0.06)] dark:border-white/10 dark:text-[#f8fafc]'
              : 'border border-transparent bg-transparent text-[#64748b] hover:text-[#0f172a] dark:text-[#7c8ea8] dark:hover:text-[#cbd5e1]'
          "
          class="min-h-[34px] cursor-pointer rounded-[7px] text-[13px] font-medium leading-[32px] transition-all duration-150"
          @click="handleModeChange('tenant')"
        >
          {{ $t('authentication.tenantLogin') }}
        </button>
      </div>

      <AuthenticationLogin
        ref="authLoginRef"
        class="login-auth-form"
        :form-schema="formSchema"
        :loading="authStore.loginLoading"
        :show-code-login="false"
        :show-forget-password="true"
        :show-qrcode-login="false"
        :show-register="false"
        :show-third-party-login="false"
        forget-password-path="/auth/forget-password"
        @submit="handleSubmit"
      >
        <!-- 标题已统一渲染在卡片顶部，置空默认标题块 -->
        <template #title><span class="hidden"></span></template>
      </AuthenticationLogin>

      <template v-if="ssoEnabled">
        <div class="my-4 flex items-center gap-3">
          <div class="h-px flex-1 bg-border"></div>
          <span class="text-muted-foreground text-xs">
            {{ $t('authentication.or') }}
          </span>
          <div class="h-px flex-1 bg-border"></div>
        </div>
        <a-button block size="large" :loading="ssoJumping" @click="onSsoLogin">
          {{ $t('authentication.ssoLogin') }}
        </a-button>
      </template>
    </div>

    <div class="text-muted-foreground mt-5 text-center text-xs">
      {{ $t('authentication.contactAdminHint') }}
    </div>
  </div>
</template>

<style>
.login-auth-form form label {
  margin-bottom: 6px;
  font-size: 13px;
  font-weight: 500;
  color: #374151;
}
html.dark .login-auth-form form label {
  color: #e2e8f0;
}
html.dark .login-mode-switch .is-active {
  background-color: #1b2940;
  box-shadow: none;
}
html.dark .login-auth-form input.border-input {
  background-color: #131e31 !important;
  border-color: rgba(255, 255, 255, 0.1) !important;
  color: #f8fafc !important;
  transition:
    border-color 0.18s ease,
    box-shadow 0.18s ease,
    background-color 0.18s ease;
}
html.dark .login-auth-form input.border-input::placeholder {
  color: #6b7f99 !important;
}
html.dark .login-auth-form input.border-input:not(:focus):hover {
  border-color: rgba(255, 255, 255, 0.18) !important;
  background-color: #16233a !important;
}
html.dark .login-auth-form input.border-input:focus {
  border-color: #006be6 !important;
  background-color: #16233a !important;
  box-shadow: 0 0 0 3px rgba(0, 107, 230, 0.2) !important;
}
.login-auth-form button[aria-label='login'] {
  height: 44px;
  border-radius: 8px;
  font-weight: 600;
  box-shadow: 0 4px 14px rgba(0, 107, 230, 0.35);
}
</style>
