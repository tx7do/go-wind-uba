-- ============================================================
-- PostgreSQL 业务/管理表补充 Demo 数据（幂等）
-- 覆盖：AI 助手 / 通知域 / 站内信分类 / 组织岗位 / 租户 / Webhook / ID 映射 / 导入任务
-- ============================================================

-- 1. 租户 sys_tenants
INSERT INTO sys_tenants (id, created_at, updated_at, name, code, domain, industry, status, type, audit_status, subscription_plan, remark)
VALUES
  (1, NOW(), NOW(), '风行默认租户', 'default', 'demo.gowind.local', '互联网/数据分析', 'ON', 'PAID', 'APPROVED', 'enterprise', '系统默认演示租户'),
  (2, NOW(), NOW(), '星辰互动游戏', 'star-game', 'star.gowind.local', '游戏', 'ON', 'PAID', 'APPROVED', 'pro', '示例游戏业务租户')
ON CONFLICT (id) DO NOTHING;

-- 2. 组织部门 sys_org_units
INSERT INTO sys_org_units (id, created_at, updated_at, tenant_id, name, code, path, type, status, sort_order, description)
VALUES
  (1, NOW(), NOW(), 1, '风行科技总部', 'hq',     '/1',     'COMPANY',    'ON', 1, '集团总部'),
  (2, NOW(), NOW(), 1, '数据平台部',   'data',   '/1/2',   'DEPARTMENT', 'ON', 2, '负责 UBA 采集、数仓与分析引擎'),
  (3, NOW(), NOW(), 1, '增长运营部',   'growth', '/1/3',   'DEPARTMENT', 'ON', 3, '负责分群、触达与 AB 实验'),
  (4, NOW(), NOW(), 1, '风控安全部',   'risk',   '/1/4',   'DEPARTMENT', 'ON', 4, '负责反作弊与审计合规')
ON CONFLICT (id) DO NOTHING;

-- 3. 岗位 sys_positions
INSERT INTO sys_positions (id, created_at, updated_at, tenant_id, name, code, org_unit_id, job_family, job_grade, level, headcount, is_key_position, status, sort_order)
VALUES
  (1, NOW(), NOW(), 1, '数据分析师',   'data_analyst', 2, 'DATA', 'P6', 6, 4, false, 'ON', 1),
  (2, NOW(), NOW(), 1, '数据工程专家', 'data_eng',     2, 'TECH', 'P7', 7, 3, true,  'ON', 2),
  (3, NOW(), NOW(), 1, '增长运营经理', 'growth_mgr',   3, 'OPS',  'M1', 7, 2, true,  'ON', 3),
  (4, NOW(), NOW(), 1, '风控策略专家', 'risk_expert',  4, 'RISK', 'P7', 7, 2, true,  'ON', 4)
ON CONFLICT (id) DO NOTHING;

-- 4. 站内信分类 internal_message_categories
INSERT INTO internal_message_categories (id, created_at, updated_at, tenant_id, name, code, is_enabled, sort_order, remark)
VALUES
  (1, NOW(), NOW(), 1, '系统公告', 'system',   true, 1, '平台升级与维护通知'),
  (2, NOW(), NOW(), 1, '指标告警', 'alert',    true, 2, '监控指标异常触发'),
  (3, NOW(), NOW(), 1, '任务报告', 'report',   true, 3, '定时报表与导入结果')
ON CONFLICT (id) DO NOTHING;

-- 5. 通知渠道 sys_notification_channels
INSERT INTO sys_notification_channels (id, created_at, updated_at, name, type, status, smtp_host, smtp_port, smtp_from, smtp_from_name, smtp_tls, webhook_url, webhook_sign_style, remark)
VALUES
  (1, NOW(), NOW(), '平台默认邮件', 'EMAIL',   'ON', 'smtp.example.com', 587, 'noreply@gowind.local', 'GoWind UBA', 'START_TLS', NULL, NULL, '用于报告与告警邮件'),
  (2, NOW(), NOW(), '飞书告警群',   'WEBHOOK', 'ON', NULL, NULL, NULL, NULL, NULL, 'https://open.feishu.cn/open-apis/bot/v2/hook/demo', 'FEISHU', '线上指标告警推送'),
  (3, NOW(), NOW(), '企微运营群',   'WEBHOOK', 'ON', NULL, NULL, NULL, NULL, NULL, 'https://qyapi.weixin.qq.com/cgi-bin/webhook/send?key=demo', 'WECOM', '增长活动数据同步')
ON CONFLICT (id) DO NOTHING;

-- 6. 通知模板 notification_templates
INSERT INTO notification_templates (id, created_at, updated_at, name, code, title_template, content_template, is_enabled, remark)
VALUES
  (1, NOW(), NOW(), '指标告警通知', 'metric_alert',    '[告警] {{.ruleName}} 触发阈值', '指标 {{.metric}} 当前值 {{.value}}，超过阈值 {{.threshold}}，请及时处理。', true, '默认告警模板'),
  (2, NOW(), NOW(), '日报定时推送', 'daily_report',    '[日报] {{.date}} 核心数据汇总', '活跃用户：{{.dau}}，新增事件：{{.events}}，付费金额：{{.revenue}}。', true, '每日核心指标摘要'),
  (3, NOW(), NOW(), '数据导入完成', 'import_finished', '[导入] {{.jobName}} 执行完成', '共处理 {{.total}} 条记录，成功 {{.imported}}，失败 {{.failed}}。', true, '导入任务结果通知')
ON CONFLICT (id) DO NOTHING;

-- 7. 通知投递记录 sys_notification_deliveries
INSERT INTO sys_notification_deliveries (id, created_at, updated_at, event_type, channel, channel_id, recipient_user_id, target, status, attempts, sent_at)
VALUES
  (1, NOW() - INTERVAL '2 hour', NOW() - INTERVAL '2 hour', 'ALERT_TRIGGERED', 'WEBHOOK', 2, 1, 'https://open.feishu.cn/.../demo', 'SUCCESS', 1, NOW() - INTERVAL '2 hour'),
  (2, NOW() - INTERVAL '1 day',  NOW() - INTERVAL '1 day',  'REPORT_DAILY',    'EMAIL',   1, 1, 'admin@gowind.local',            'SUCCESS', 1, NOW() - INTERVAL '1 day'),
  (3, NOW() - INTERVAL '4 hour', NOW() - INTERVAL '4 hour', 'ALERT_TRIGGERED', 'WEBHOOK', 3, 1, 'https://qyapi.weixin.qq.com/...','FAILED',  3, NULL)
ON CONFLICT (id) DO NOTHING;

-- 8. AI 模型提供商 sys_ai_providers
INSERT INTO sys_ai_providers (id, created_at, updated_at, is_enabled, name, model_type, model_name, base_url, api_key_hint, timeout_seconds, is_default, remark)
VALUES
  (1, NOW(), NOW(), true,  'DeepSeek R1（演示）', 'OPENAI', 'deepseek-chat',      'https://api.deepseek.com/v1', 'sk-****demo', 60, true,  '默认对话与智能问数模型'),
  (2, NOW(), NOW(), true,  'OpenAI GPT-4o（备用）', 'OPENAI', 'gpt-4o-mini',      'https://api.openai.com/v1',   'sk-****oai',  60, false, '备选云端模型'),
  (3, NOW(), NOW(), false, '本地 Ollama',          'OLLAMA', 'qwen2.5:14b',       'http://127.0.0.1:11434',      '',            90, false, '私有化离线推理')
ON CONFLICT (id) DO NOTHING;

-- 9. AI 知识库 sys_ai_knowledge_bases
INSERT INTO sys_ai_knowledge_bases (id, created_at, updated_at, tenant_id, name, description, provider_id, embedding_model, user_id)
VALUES
  (1, NOW(), NOW(), 1, 'UBA 埋点与事件规范', '收录全部埋点 Schema、命名规范与 SDK 接入文档', 1, 'text-embedding-3-small', 1),
  (2, NOW(), NOW(), 1, '分析模型业务手册',   '25 种分析模型的业务口径、SQL 示例与解读指引', 1, 'text-embedding-3-small', 1)
ON CONFLICT (id) DO NOTHING;

-- 10. AI 知识库文档 sys_ai_docs
INSERT INTO sys_ai_docs (id, created_at, updated_at, tenant_id, name, chunk_count, status, user_id, base_id)
VALUES
  (1, NOW(), NOW(), 1, 'Web_SDK_接入规范_v2.md',   18, 'INDEXED', 1, 1),
  (2, NOW(), NOW(), 1, '核心事件字典_2026.md',     24, 'INDEXED', 1, 1),
  (3, NOW(), NOW(), 1, '漏斗与留存口径说明.md',    15, 'INDEXED', 1, 2),
  (4, NOW(), NOW(), 1, '游戏付费分层分析指南.md',  12, 'INDEXED', 1, 2)
ON CONFLICT (id) DO NOTHING;

-- 11. AI 对话 sys_ai_conversations
INSERT INTO sys_ai_conversations (id, created_at, updated_at, tenant_id, title, provider_id, user_id, last_message_at)
VALUES
  (1, NOW() - INTERVAL '1 hour', NOW() - INTERVAL '50 minute', 1, '近 7 天活跃用户变化分析', 1, 1, NOW() - INTERVAL '50 minute'),
  (2, NOW() - INTERVAL '1 day',  NOW() - INTERVAL '23 hour',   1, 'Web SDK 离线队列排查',   1, 1, NOW() - INTERVAL '23 hour')
ON CONFLICT (id) DO NOTHING;

-- 12. AI 对话消息 sys_ai_messages
INSERT INTO sys_ai_messages (id, created_at, updated_at, tenant_id, role, content, model_name, prompt_tokens, completion_tokens, duration_ms, user_id, conversation_id)
VALUES
  (1, NOW() - INTERVAL '55 minute', NOW() - INTERVAL '55 minute', 1, 'USER',      '帮我总结一下近 7 天各平台的活跃分布',             '',              0,   0,    0, 1, 1),
  (2, NOW() - INTERVAL '54 minute', NOW() - INTERVAL '54 minute', 1, 'ASSISTANT', '当前 **iOS** 占比最高（57.3%），其次是 **Android**（24.4%）、**Web**（12.2%）和 **小程序**（6.1%）。建议重点关注小程序端拉新转化。', 'deepseek-chat', 420, 186, 1240, 1, 1),
  (3, NOW() - INTERVAL '23 hour',   NOW() - INTERVAL '23 hour',   1, 'USER',      '如何排查 Web SDK 弱网丢事件问题？',               '',              0,   0,    0, 1, 2),
  (4, NOW() - INTERVAL '23 hour',   NOW() - INTERVAL '23 hour',   1, 'ASSISTANT', '请检查：1）离线队列上限与持久化开关；2）`sendBeacon` 在页面卸载时是否超 64KB；3）collector 返回状态码与重试退避策略。', 'deepseek-chat', 380, 210, 1480, 1, 2)
ON CONFLICT (id) DO NOTHING;

-- 13. AI 租户配额 sys_ai_tenant_quotas
INSERT INTO sys_ai_tenant_quotas (id, created_at, updated_at, tenant_id, monthly_token_limit)
VALUES
  (1, NOW(), NOW(), 1, 2000000)
ON CONFLICT (id) DO NOTHING;

-- 14. AI 用量流水 sys_ai_usage_logs
INSERT INTO sys_ai_usage_logs (id, created_at, tenant_id, provider_id, conversation_id, user_id, model_name, prompt_tokens, completion_tokens, total_tokens, duration_ms)
VALUES
  (1, NOW() - INTERVAL '54 minute', 1, 1, 1, 1, 'deepseek-chat', 420, 186, 606,  1240),
  (2, NOW() - INTERVAL '23 hour',   1, 1, 2, 1, 'deepseek-chat', 380, 210, 590,  1480),
  (3, NOW() - INTERVAL '2 day',     1, 2, 1, 1, 'gpt-4o-mini',   512, 240, 752,  980),
  (4, NOW() - INTERVAL '3 day',     1, 1, 2, 1, 'deepseek-chat', 640, 310, 950,  1620)
ON CONFLICT (id) DO NOTHING;

-- 15. Webhook uba_webhooks
INSERT INTO uba_webhooks (id, created_at, updated_at, tenant_id, name, app_id, url, secret, event_types, enabled, failure_count)
VALUES
  (1, NOW(), NOW(), 1, '支付风险实时回调', 'demo_game_001', 'https://example.com/webhooks/risk', 'wh_demo_secret_01', '["fraud_payment","device_anomaly"]'::jsonb, true, 0),
  (2, NOW(), NOW(), 1, '高价值用户入群通知', 'demo_shop_002', 'https://example.com/webhooks/vip',  'wh_demo_secret_02', '["pay_success"]'::jsonb, true, 0)
ON CONFLICT (id) DO NOTHING;

-- 16. ID 映射 uba_id_mappings
INSERT INTO uba_id_mappings (id, created_at, updated_at, tenant_id, global_user_id, id_type, id_value, confidence, link_source, first_seen, last_seen, is_active, properties)
VALUES
  (1, NOW(), NOW(), 1, 'gu_1001', 'device_id',  'dev_ios_1001',     1.0,  'login', NOW() - INTERVAL '3 day', NOW(), true, '{}'::jsonb),
  (2, NOW(), NOW(), 1, 'gu_1001', 'account_id', 'acc_1001',         1.0,  'login', NOW() - INTERVAL '3 day', NOW(), true, '{}'::jsonb),
  (3, NOW(), NOW(), 1, 'gu_1002', 'device_id',  'dev_android_1002', 1.0,  'login', NOW() - INTERVAL '3 day', NOW(), true, '{}'::jsonb),
  (4, NOW(), NOW(), 1, 'gu_1003', 'open_id',    'wx_oid_1003',      0.95, 'oauth', NOW() - INTERVAL '2 day', NOW(), true, '{}'::jsonb)
ON CONFLICT (id) DO NOTHING;

-- 17. 数据导入任务 uba_import_jobs
INSERT INTO uba_import_jobs (id, created_at, updated_at, tenant_id, name, app_id, total_count, imported_count, failed_count, status, errors, started_at, finished_at, duration_ms)
VALUES
  (1, NOW() - INTERVAL '2 hour', NOW() - INTERVAL '2 hour', 1, '历史订单埋点回补_202612', 'demo_shop_002', 1200, 1198, 2, 'COMPLETED', '[]'::jsonb, NOW() - INTERVAL '125 minute', NOW() - INTERVAL '120 minute', 300000),
  (2, NOW() - INTERVAL '1 day',  NOW() - INTERVAL '1 day',  1, '渠道激活事件导入',        'demo_game_001', 500,  500,  0, 'COMPLETED', '[]'::jsonb, NOW() - INTERVAL '1450 minute', NOW() - INTERVAL '1448 minute', 120000)
ON CONFLICT (id) DO NOTHING;

-- 重置序列，避免后续新建主键冲突
SELECT setval(pg_get_serial_sequence('sys_tenants','id'),                  COALESCE((SELECT MAX(id) FROM sys_tenants), 1));
SELECT setval(pg_get_serial_sequence('sys_org_units','id'),                COALESCE((SELECT MAX(id) FROM sys_org_units), 1));
SELECT setval(pg_get_serial_sequence('sys_positions','id'),                COALESCE((SELECT MAX(id) FROM sys_positions), 1));
SELECT setval(pg_get_serial_sequence('internal_message_categories','id'),  COALESCE((SELECT MAX(id) FROM internal_message_categories), 1));
SELECT setval(pg_get_serial_sequence('sys_notification_channels','id'),    COALESCE((SELECT MAX(id) FROM sys_notification_channels), 1));
SELECT setval(pg_get_serial_sequence('notification_templates','id'),       COALESCE((SELECT MAX(id) FROM notification_templates), 1));
SELECT setval(pg_get_serial_sequence('sys_notification_deliveries','id'),  COALESCE((SELECT MAX(id) FROM sys_notification_deliveries), 1));
SELECT setval(pg_get_serial_sequence('sys_ai_providers','id'),             COALESCE((SELECT MAX(id) FROM sys_ai_providers), 1));
SELECT setval(pg_get_serial_sequence('sys_ai_knowledge_bases','id'),       COALESCE((SELECT MAX(id) FROM sys_ai_knowledge_bases), 1));
SELECT setval(pg_get_serial_sequence('sys_ai_docs','id'),                  COALESCE((SELECT MAX(id) FROM sys_ai_docs), 1));
SELECT setval(pg_get_serial_sequence('sys_ai_conversations','id'),         COALESCE((SELECT MAX(id) FROM sys_ai_conversations), 1));
SELECT setval(pg_get_serial_sequence('sys_ai_messages','id'),              COALESCE((SELECT MAX(id) FROM sys_ai_messages), 1));
SELECT setval(pg_get_serial_sequence('sys_ai_tenant_quotas','id'),         COALESCE((SELECT MAX(id) FROM sys_ai_tenant_quotas), 1));
SELECT setval(pg_get_serial_sequence('sys_ai_usage_logs','id'),            COALESCE((SELECT MAX(id) FROM sys_ai_usage_logs), 1));
SELECT setval(pg_get_serial_sequence('uba_webhooks','id'),                 COALESCE((SELECT MAX(id) FROM uba_webhooks), 1));
SELECT setval(pg_get_serial_sequence('uba_id_mappings','id'),              COALESCE((SELECT MAX(id) FROM uba_id_mappings), 1));
SELECT setval(pg_get_serial_sequence('uba_import_jobs','id'),              COALESCE((SELECT MAX(id) FROM uba_import_jobs), 1));
