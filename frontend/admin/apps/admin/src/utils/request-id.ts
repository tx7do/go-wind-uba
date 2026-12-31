/**
 * 请求 ID 生成器：优先 crypto.randomUUID，非安全上下文退化为时间随机串。
 *
 * 供裸 fetch 通道（服务端导出等绕过请求拦截器的请求）手动补 X-Request-ID，
 * 与后端链首 requestID() 中间件配合，保证同一请求的审计行共享同一 request_id。
 */
export function newRequestId(): string {
  try {
    const id = globalThis.crypto?.randomUUID?.();
    if (typeof id === 'string' && id.length > 0) {
      return id;
    }
  } catch {
    // 非安全上下文（HTTP 局域网）randomUUID 可能缺失或抛错——本地兜底无需上抛。
  }
  return Math.random().toString(36).slice(2) + Date.now().toString(36);
}
