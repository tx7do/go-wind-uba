import type {
  authenticationservicev1_LoginRequest,
  authenticationservicev1_LoginResponse,
} from '#/generated/api/admin/service/v1';

import {
  useMutation,
  type UseMutationOptions,
} from '@tanstack/vue-query';

import { apiClient } from '#/api/client';
import { queryClient } from '#/plugins/vue-query';
import { newRequestId } from '#/utils/request-id';

const apiBase = () => (import.meta.env.VITE_GLOB_API_URL ?? '').replace(/\/$/, '');

export interface CaptchaResponse {
  captchaId: string;
  imageBase64: string;
}

/** 获取图形验证码（渐进式验证码触发时调用）。 */
export async function fetchGenerateCaptcha(): Promise<CaptchaResponse> {
  const res = await fetch(`${apiBase()}/admin/v1/captcha:generate`, {
    headers: { 'X-Request-ID': newRequestId() },
  });
  if (!res.ok) {
    throw new Error(`generate captcha failed (${res.status})`);
  }
  return (await res.json()) as CaptchaResponse;
}

export class CaptchaRequiredError extends Error {
  reason: string;
  constructor(reason: string, message: string) {
    super(message);
    this.name = 'CaptchaRequiredError';
    this.reason = reason;
  }
}

// 供非 Vue 上下文使用的纯函数
export async function login(
  request: authenticationservicev1_LoginRequest,
  captcha?: { captchaId?: string; captchaValue?: string },
): Promise<authenticationservicev1_LoginResponse> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    'X-Request-ID': newRequestId(),
  };
  if (captcha?.captchaId && captcha?.captchaValue) {
    headers['X-Captcha-Id'] = captcha.captchaId;
    headers['X-Captcha-Value'] = captcha.captchaValue;
  }
  const res = await fetch(`${apiBase()}/admin/v1/login`, {
    method: 'POST',
    headers,
    body: JSON.stringify(request),
  });
  if (!res.ok) {
    let payload: any = null;
    try {
      payload = await res.json();
    } catch {
      payload = null;
    }
    const reason = payload?.reason ?? '';
    const msg = payload?.message || `login failed (${res.status})`;
    if (reason === 'CAPTCHA_REQUIRED' || reason === 'CAPTCHA_INVALID') {
      throw new CaptchaRequiredError(reason, msg);
    }
    const err = new Error(msg) as Error & { reason?: string; status?: number };
    err.reason = reason;
    err.status = res.status;
    throw err;
  }
  return (await res.json()) as authenticationservicev1_LoginResponse;
}

export async function logout() {
  return apiClient.authenticationService.Logout({});
}

export async function refreshToken(refreshToken: string) {
  return apiClient.authenticationService.RefreshToken({
    grant_type: 'refresh_token',
    refresh_token: refreshToken ?? '',
  });
}

// ------------------------------
// 企业单点登录（开源构建恒不可用，按 capabilities 显隐）
// ------------------------------

/** 查询平台已授权的企业能力清单(公开接口)。 */
export async function fetchCapabilities(): Promise<string[]> {
  const resp = await apiClient.authenticationService.Capabilities({});
  return resp?.capabilities ?? [];
}

/** 生成 IdP 授权地址与 state;前端拿到 authorize_url 后整页跳转。 */
export async function ssoAuthorize() {
  return apiClient.authenticationService.SsoAuthorize({});
}

/** 授权码换平台令牌;返回与密码登录同构的令牌结构。 */
export async function ssoCallback(code: string, state: string) {
  return apiClient.authenticationService.SsoCallback({
    code,
    provider: '',
    state,
  });
}

// ------------------------------
// 登录（Mutation）
// ------------------------------
export function useLogin(
  options?: UseMutationOptions<
    authenticationservicev1_LoginResponse,
    Error,
    authenticationservicev1_LoginRequest
  >,
) {
  return useMutation({
    mutationFn: (req) => login(req),
    ...options,
  });
}

// ------------------------------
// 登录（预构建 Mutation，供 Store / 非 Vue 上下文使用）
// ------------------------------
export const loginMutation = queryClient.getMutationCache().build(queryClient, {
  mutationKey: ['login'],
  mutationFn: login,
  retry: 0,
});

// ------------------------------
// 登出（Mutation）
// ------------------------------
export function useLogout(options?: UseMutationOptions<object, Error, object>) {
  return useMutation({
    mutationFn: () => logout(),
    ...options,
  });
}

// ------------------------------
// 登出（预构建 Mutation，供 Store / 非 Vue 上下文使用）
// ------------------------------
export const logoutMutation = queryClient
  .getMutationCache()
  .build(queryClient, {
    mutationKey: ['logout'],
    mutationFn: logout,
    retry: 0,
  });

// ------------------------------
// 刷新 Token（Mutation）
// ------------------------------
export function useRefreshToken(
  options?: UseMutationOptions<
    authenticationservicev1_LoginResponse,
    Error,
    authenticationservicev1_LoginRequest
  >,
) {
  return useMutation({
    mutationFn: (req) => refreshToken(req.refresh_token ?? ''),
    ...options,
  });
}

// ------------------------------
// 刷新 Token（预构建 Mutation，供 Store / 非 Vue 上下文使用）
// ------------------------------
export const refreshTokenMutation = queryClient
  .getMutationCache()
  .build(queryClient, {
    mutationKey: ['refreshToken'],
    mutationFn: refreshToken,
    retry: 0,
  });
