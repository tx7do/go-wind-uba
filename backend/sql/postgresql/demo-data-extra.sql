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
  (1, NOW(), NOW(), true,  'DeepSeek R1（演示）', 'CLOUD', 'deepseek-chat',      'https://api.deepseek.com/v1', 'sk-****demo', 60, true,  '默认对话与智能问数模型'),
  (2, NOW(), NOW(), true,  'OpenAI GPT-4o（备用）', 'CLOUD', 'gpt-4o-mini',      'https://api.openai.com/v1',   'sk-****oai',  60, false, '备选云端模型'),
  (3, NOW(), NOW(), false, '本地 Ollama',          'LOCAL', 'qwen2.5:14b',       'http://127.0.0.1:11434',      '',            90, false, '私有化离线推理')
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

-- 18. 用户分群 uba_segments（幂等，tenant_id=0 对齐默认管理后台视图）
INSERT INTO uba_segments (id, created_at, updated_at, tenant_id, name, description, definition, refresh_interval_minutes, max_users, user_count, last_refreshed_at, enabled)
VALUES
  (2, NOW() - INTERVAL '3 day', NOW() - INTERVAL '1 hour', 0, '近7天高频活跃用户', '近 7 天触发 app_launch >= 3 次的核心活跃用户', '{"limit": 5000, "include": [{"minTimes": 3, "eventName": "app_launch"}], "timeRange": {"startMs": "1798089600000", "endMs": "1798694400000"}}'::jsonb, 60, 50000, 6, NOW() - INTERVAL '1 hour', true),
  (3, NOW() - INTERVAL '5 day', NOW() - INTERVAL '2 hour', 0, '核心付费用户',       '近 30 天内有成功付费记录（pay_success >= 1）',       '{"limit": 5000, "include": [{"minTimes": 1, "eventName": "pay_success"}], "timeRange": {"startMs": "1796102400000", "endMs": "1798694400000"}}'::jsonb, 1440, 50000, 4, NOW() - INTERVAL '2 hour', true),
  (4, NOW() - INTERVAL '7 day', NOW() - INTERVAL '3 hour', 0, '加购未付费潜力客群', '加购商品但尚未完成支付，适合营销触达召回',           '{"limit": 5000, "include": [{"minTimes": 1, "eventName": "add_to_cart"}], "exclude": [{"minTimes": 1, "eventName": "pay_success"}]}'::jsonb, 360, 50000, 5, NOW() - INTERVAL '3 hour', true),
  (5, NOW() - INTERVAL '14 day', NOW() - INTERVAL '1 day', 0, '流失预警用户',       '超过 30 天未活跃的历史用户（已停用示例）',           '{"limit": 5000, "include": [{"minTimes": 1, "eventName": "app_launch"}]}'::jsonb, 0, 50000, 3, NOW() - INTERVAL '1 day', false)
ON CONFLICT (id) DO NOTHING;

INSERT INTO uba_segment_users (created_at, updated_at, tenant_id, segment_id, user_id)
VALUES
  (NOW(), NOW(), 0, 2, 1001), (NOW(), NOW(), 0, 2, 1002), (NOW(), NOW(), 0, 2, 1003),
  (NOW(), NOW(), 0, 2, 1008), (NOW(), NOW(), 0, 2, 1015), (NOW(), NOW(), 0, 2, 1022),
  (NOW(), NOW(), 0, 3, 1001), (NOW(), NOW(), 0, 3, 1002), (NOW(), NOW(), 0, 3, 1015), (NOW(), NOW(), 0, 3, 1029),
  (NOW(), NOW(), 0, 4, 1003), (NOW(), NOW(), 0, 4, 1008), (NOW(), NOW(), 0, 4, 1012), (NOW(), NOW(), 0, 4, 1022), (NOW(), NOW(), 0, 4, 1029),
  (NOW(), NOW(), 0, 5, 2001), (NOW(), NOW(), 0, 5, 2002), (NOW(), NOW(), 0, 5, 2003)
ON CONFLICT (segment_id, user_id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('uba_segments','id'),      COALESCE((SELECT MAX(id) FROM uba_segments), 1));
SELECT setval(pg_get_serial_sequence('uba_segment_users','id'), COALESCE((SELECT MAX(id) FROM uba_segment_users), 1));

-- 19. 营销触达活动 uba_campaigns（幂等，tenant_id=0）
INSERT INTO uba_campaigns (id, created_at, updated_at, tenant_id, name, description, segment_id, title, content, template_code, send_mode, scheduled_at, status, total_count, sent_count, failed_count, last_sent_at)
VALUES
  (2, NOW() - INTERVAL '2 day', NOW() - INTERVAL '1 hour', 0, '活跃用户周年福利推送', '面向近 7 天高频活跃用户发放限定徽章', 2, '周年庆限定徽章已到账', '感谢您的持续陪伴！登录即可领取周年限定徽章与 100 钻石礼包。', 'campaign_promo', 'MANUAL',    NULL,                       'SENT',      6, 6, 0, NOW() - INTERVAL '1 hour'),
  (3, NOW() - INTERVAL '1 day', NOW() - INTERVAL '30 minute', 0, '核心付费VIP专享折扣', '针对近 30 天付费用户推送 VIP 续费优惠', 3, 'VIP 专享 8 折续费礼遇', '专属优惠已生效，48 小时内续费享 8 折并赠送专属客服通道。', 'campaign_promo', 'SCHEDULED', NOW() + INTERVAL '6 hour', 'SCHEDULED', 4, 0, 0, NULL),
  (4, NOW() - INTERVAL '3 hour', NOW() - INTERVAL '10 minute', 0, '加购未付费召回草稿', '提醒加购未支付用户完成下单', 4, '您加购的商品正在热卖中', '库存紧张，现在下单可享满减券抵扣。', 'campaign_promo', 'MANUAL',    NULL,                       'DRAFT',     5, 0, 0, NULL)
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('uba_campaigns','id'), COALESCE((SELECT MAX(id) FROM uba_campaigns), 1));

-- 20. 开关与 A/B 实验 uba_feature_flags（幂等，tenant_id=0）
INSERT INTO uba_feature_flags (id, created_at, updated_at, tenant_id, key, name, description, variants, rollout_percentage, goal_event_name, enabled, started_at)
VALUES
  (2, NOW() - INTERVAL '10 day', NOW() - INTERVAL '1 day', 0, 'new-checkout-flow', '新版结算页实验', '对比简化版一键结算流程与旧版三步结算的付费转化率', '[{"key":"control","name":"对照组","weight":500},{"key":"treatment","name":"简化结算","weight":500}]'::jsonb, 100, 'pay_success', true, NOW() - INTERVAL '10 day'),
  (3, NOW() - INTERVAL '5 day',  NOW() - INTERVAL '2 hour', 0, 'home-banner-style', '首页推荐位样式', '测试卡片式与瀑布流推荐位对商品点击与加购的影响', '[{"key":"control","name":"卡片式","weight":600},{"key":"waterfall","name":"瀑布流","weight":400}]'::jsonb, 80, 'add_to_cart', true, NOW() - INTERVAL '5 day'),
  (4, NOW() - INTERVAL '20 day', NOW() - INTERVAL '3 day', 0, 'pricing-annual-discount', '年付折扣灰度', '对新用户灰度展示年付 8 折引导条', '[{"key":"control","name":"原价","weight":500},{"key":"discount_20","name":"8折引导","weight":500}]'::jsonb, 50, 'pay_success', false, NOW() - INTERVAL '20 day')
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('uba_feature_flags','id'), COALESCE((SELECT MAX(id) FROM uba_feature_flags), 1));

-- 21. 自定义看板 uba_dashboards（幂等，tenant_id=0）
INSERT INTO uba_dashboards (id, created_at, updated_at, tenant_id, name, description, widgets, enabled)
VALUES
  (2, NOW() - INTERVAL '7 day', NOW() - INTERVAL '2 hour', 0, '核心增长监控看板', '汇总近 7 天活跃趋势、事件量与平台分布', '[{"id":"w1","span":12,"model":"active-users","title":"活跃用户趋势（近7天）","paramsJson":"{\n  \"granularity\": \"DAY\",\n  \"lastDays\": 7\n}"},{"id":"w2","span":12,"model":"event-trend","title":"核心事件趋势（近7天）","paramsJson":"{\n  \"granularity\": \"DAY\",\n  \"lastDays\": 7\n}"},{"id":"w3","span":12,"model":"group-by","title":"平台分布","paramsJson":"{\n  \"dimension\": \"platform\",\n  \"metric\": \"COUNT\",\n  \"lastDays\": 7,\n  \"topN\": 6\n}"},{"id":"w4","span":12,"model":"group-by","title":"渠道分布","paramsJson":"{\n  \"dimension\": \"channel\",\n  \"metric\": \"COUNT\",\n  \"lastDays\": 7,\n  \"topN\": 6\n}"}]'::jsonb, true),
  (3, NOW() - INTERVAL '3 day', NOW() - INTERVAL '1 hour', 0, '付费转化分析看板', '跟踪付费事件趋势与渠道贡献', '[{"id":"w1","span":12,"model":"event-trend","title":"付费趋势（近30天）","paramsJson":"{\n  \"granularity\": \"DAY\",\n  \"lastDays\": 30\n}"},{"id":"w2","span":12,"model":"group-by","title":"来源渠道 TOP6","paramsJson":"{\n  \"dimension\": \"channel\",\n  \"metric\": \"COUNT\",\n  \"lastDays\": 30,\n  \"topN\": 6\n}"}]'::jsonb, true)
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('uba_dashboards','id'), COALESCE((SELECT MAX(id) FROM uba_dashboards), 1));

-- 22. 定时报告订阅 uba_report_subscriptions（幂等，tenant_id=0）
INSERT INTO uba_report_subscriptions (id, created_at, updated_at, tenant_id, name, description, model, params_json, interval_minutes, channels, enabled, last_run_at)
VALUES
  (2, NOW() - INTERVAL '7 day', NOW() - INTERVAL '2 hour', 0, '每日活跃用户摘要',   '每天汇总 DAU 与活跃趋势并发送站内信',         'active-users', '{"lastDays":7}',                                    1440, '["REPORT_CHANNEL_INTERNAL_MESSAGE"]'::jsonb, true,  NOW() - INTERVAL '2 hour'),
  (3, NOW() - INTERVAL '5 day', NOW() - INTERVAL '1 hour', 0, '平台分布周报',       '每周统计各平台事件量占比并同步 Webhook',      'group-by',     '{"dimension":"platform","metric":"COUNT","topN":8}', 10080, '["REPORT_CHANNEL_INTERNAL_MESSAGE","REPORT_CHANNEL_WEBHOOK"]'::jsonb, true, NOW() - INTERVAL '1 day'),
  (4, NOW() - INTERVAL '3 day', NOW() - INTERVAL '1 day',  0, '付费漏斗日报（暂停）','跟踪首页→加购→付费关键步骤转化率',             'funnel',       '{"steps":[{"eventName":"view_home"},{"eventName":"add_to_cart"},{"eventName":"pay_success"}]}', 1440, '["REPORT_CHANNEL_WEBHOOK"]'::jsonb, false, NULL)
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('uba_report_subscriptions','id'), COALESCE((SELECT MAX(id) FROM uba_report_subscriptions), 1));

-- 23. 指标告警规则 uba_alert_rules（幂等，tenant_id=0）
INSERT INTO uba_alert_rules (id, created_at, updated_at, tenant_id, name, description, event_name, aggregator, comparison, threshold, window_minutes, silence_minutes, channels, enabled, last_triggered_at)
VALUES
  (2, NOW() - INTERVAL '10 day', NOW() - INTERVAL '1 hour', 0, '小时付费跌零告警', '每小时成功付费笔数低于 5 时触发告警',     'pay_success', 'COUNT',        'LT',  5,    60,   120, '["INTERNAL_MESSAGE","WEBHOOK"]'::jsonb, true,  NOW() - INTERVAL '3 hour'),
  (3, NOW() - INTERVAL '7 day',  NOW() - INTERVAL '2 hour', 0, '日活跃骤降告警',   '近 24 小时活跃用户数低于 10 时通知运营群',  'app_launch',  'ACTIVE_USERS', 'LT',  10,   1440, 240, '["INTERNAL_MESSAGE"]'::jsonb,           true,  NULL),
  (4, NOW() - INTERVAL '14 day', NOW() - INTERVAL '1 day',  0, '大额交易异常波动', '单小时支付总金额超过 50000 触发风控提醒',   'pay_success', 'SUM_AMOUNT',   'GTE', 50000,60,   60,  '["WEBHOOK"]'::jsonb,                    false, NULL)
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('uba_alert_rules','id'), COALESCE((SELECT MAX(id) FROM uba_alert_rules), 1));

-- 24. 会话回放录制 uba_replay_chunks（幂等，tenant_id=0，含最小合法 rrweb 快照：NodeType.Element=2）
INSERT INTO uba_replay_chunks (created_at, updated_at, tenant_id, app_id, session_id, device_id, user_id, page_url, chunk_seq, events_json, event_count, duration_ms)
VALUES
  (NOW() - INTERVAL '2 hour', NOW() - INTERVAL '2 hour', 0, 'demo-app', 'replay_demo_1001_001', 'dev_ios_1001', 1001, 'https://demo.gowind.cloud/home',        1, '[{"type":4,"data":{"href":"https://demo.gowind.cloud/home","width":1280,"height":720},"timestamp":1798690000000},{"type":2,"data":{"node":{"type":0,"id":1,"childNodes":[{"type":1,"id":2,"name":"html","publicId":"","systemId":""},{"type":2,"id":3,"tagName":"html","attributes":{},"childNodes":[{"type":2,"id":4,"tagName":"head","attributes":{},"childNodes":[]},{"type":2,"id":5,"tagName":"body","attributes":{"style":"margin:0;padding:48px;font-family:system-ui,sans-serif;background:#0f172a;color:#f8fafc;"},"childNodes":[{"type":2,"id":6,"tagName":"div","attributes":{"style":"max-width:760px;margin:0 auto;padding:36px;border-radius:16px;background:#111827;border:1px solid #1e2a3f;"},"childNodes":[{"type":2,"id":7,"tagName":"h1","attributes":{"style":"margin:0 0 12px;font-size:28px;color:#38bdf8;"},"childNodes":[{"type":3,"id":8,"textContent":"GoWind UBA Demo Store"}]},{"type":2,"id":9,"tagName":"p","attributes":{"style":"margin:0 0 24px;font-size:15px;color:#94a3b8;line-height:1.6;"},"childNodes":[{"type":3,"id":10,"textContent":"User 1001 browsing homepage and clicking featured product card."}]},{"type":2,"id":11,"tagName":"div","attributes":{"style":"display:inline-block;padding:10px 20px;border-radius:8px;background:#2563eb;color:#ffffff;font-weight:600;font-size:14px;"},"childNodes":[{"type":3,"id":12,"textContent":"Explore Featured Product"}]}]}]}]}]},"initialOffset":{"left":0,"top":0}},"timestamp":1798690000100},{"type":3,"data":{"source":1,"positions":[{"x":220,"y":120,"id":7,"timeOffset":0},{"x":380,"y":180,"id":9,"timeOffset":800},{"x":190,"y":240,"id":11,"timeOffset":1600}]},"timestamp":1798690002500}]', 3, 2500),
  (NOW() - INTERVAL '1 hour', NOW() - INTERVAL '1 hour', 0, 'demo-app', 'replay_demo_1002_001', 'dev_web_1002', 1002, 'https://demo.gowind.cloud/product/101', 1, '[{"type":4,"data":{"href":"https://demo.gowind.cloud/product/101","width":1280,"height":720},"timestamp":1798693000000},{"type":2,"data":{"node":{"type":0,"id":1,"childNodes":[{"type":1,"id":2,"name":"html","publicId":"","systemId":""},{"type":2,"id":3,"tagName":"html","attributes":{},"childNodes":[{"type":2,"id":4,"tagName":"head","attributes":{},"childNodes":[]},{"type":2,"id":5,"tagName":"body","attributes":{"style":"margin:0;padding:48px;font-family:system-ui,sans-serif;background:#0f172a;color:#f8fafc;"},"childNodes":[{"type":2,"id":6,"tagName":"div","attributes":{"style":"max-width:760px;margin:0 auto;padding:36px;border-radius:16px;background:#111827;border:1px solid #1e2a3f;"},"childNodes":[{"type":2,"id":7,"tagName":"h1","attributes":{"style":"margin:0 0 12px;font-size:28px;color:#34d399;"},"childNodes":[{"type":3,"id":8,"textContent":"Product Detail #101"}]},{"type":2,"id":9,"tagName":"p","attributes":{"style":"margin:0 0 24px;font-size:15px;color:#94a3b8;line-height:1.6;"},"childNodes":[{"type":3,"id":10,"textContent":"User 1002 reviewing specifications and checkout flow."}]},{"type":2,"id":11,"tagName":"div","attributes":{"style":"display:inline-block;padding:10px 20px;border-radius:8px;background:#10b981;color:#ffffff;font-weight:600;font-size:14px;"},"childNodes":[{"type":3,"id":12,"textContent":"Add to Cart"}]}]}]}]}]},"initialOffset":{"left":0,"top":0}},"timestamp":1798693000100},{"type":3,"data":{"source":1,"positions":[{"x":240,"y":140,"id":7,"timeOffset":0},{"x":420,"y":190,"id":9,"timeOffset":900},{"x":180,"y":240,"id":11,"timeOffset":1800}]},"timestamp":1798693003000}]', 3, 3000)
ON CONFLICT (session_id, chunk_seq) DO NOTHING;

SELECT setval(pg_get_serial_sequence('uba_replay_chunks','id'), COALESCE((SELECT MAX(id) FROM uba_replay_chunks), 1));

-- 25. 可视化埋点规则 uba_visual_events（幂等，tenant_id=0）
INSERT INTO uba_visual_events (id, created_at, updated_at, tenant_id, app_id, event_name, display_name, page_url, element_xpath, match_type, enabled, remark)
VALUES
  (2, NOW() - INTERVAL '7 day', NOW() - INTERVAL '1 day', 0, 'demo_shop_002', 'add_to_cart_btn',   '加入购物车按钮', 'https://demo.gowind.cloud/product/', '//button[@data-action="add-to-cart"]', 'XPATH_EXACT',  true,  '商品详情页主加购按钮'),
  (3, NOW() - INTERVAL '5 day', NOW() - INTERVAL '2 hour', 0, 'demo_shop_002', 'checkout_submit',  '提交订单按钮',   'https://demo.gowind.cloud/checkout', '//form[@id="checkout"]//button',        'XPATH_PREFIX', true,  '结算页提交按钮前缀匹配'),
  (4, NOW() - INTERVAL '3 day', NOW() - INTERVAL '1 day', 0, 'demo_content_003', 'share_article',  '分享文章按钮',   'https://demo.gowind.cloud/article/', '//div[@class="share-bar"]/button[1]',  'XPATH_EXACT',  false, '内容页分享按钮（灰度暂停）')
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('uba_visual_events','id'), COALESCE((SELECT MAX(id) FROM uba_visual_events), 1));

-- 26. 用户标签 uba_user_tags（幂等，tenant_id=0，关联现有 5 个标签定义）
INSERT INTO uba_user_tags (id, tenant_id, created_at, updated_at, user_id, tag_id, value, value_label, confidence, source, effective_time, expire_time, is_active)
VALUES
  (1, 0, NOW() - INTERVAL '5 day', NOW() - INTERVAL '1 hour', 1001, 1, '4',    'VIP 4 核心会员', 0.96, 'rule',   NOW() - INTERVAL '5 day',  NOW() + INTERVAL '85 day', true),
  (2, 0, NOW() - INTERVAL '5 day', NOW() - INTERVAL '1 hour', 1001, 2, 'true', '高价值付费用户', 1.00, 'rule',   NOW() - INTERVAL '5 day',  NOW() + INTERVAL '85 day', true),
  (3, 0, NOW() - INTERVAL '3 day', NOW() - INTERVAL '2 hour', 1001, 5, 'true', '近7天新激活用户', 0.92, 'rule',   NOW() - INTERVAL '3 day',  NOW() + INTERVAL '4 day',  true),
  (4, 0, NOW() - INTERVAL '4 day', NOW() - INTERVAL '2 hour', 1002, 2, 'true', '付费用户',       0.98, 'rule',   NOW() - INTERVAL '4 day',  NOW() + INTERVAL '86 day', true),
  (5, 0, NOW() - INTERVAL '2 day', NOW() - INTERVAL '1 hour', 1003, 3, 'true', '高风险关注',     0.85, 'manual', NOW() - INTERVAL '2 day',  NOW() + INTERVAL '28 day', true),
  (6, 0, NOW() - INTERVAL '1 day', NOW() - INTERVAL '1 hour', 2001, 4, 'true', '30天未活跃流失', 0.91, 'model',  NOW() - INTERVAL '1 day',  NOW() + INTERVAL '29 day', true)
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('uba_user_tags','id'), COALESCE((SELECT MAX(id) FROM uba_user_tags), 1));

-- 27. Webhook 投递日志 uba_webhook_delivery_logs（幂等，tenant_id=0）
INSERT INTO uba_webhook_delivery_logs (id, created_at, updated_at, tenant_id, webhook_id, event_type, payload, status_code, response_body, retry_count, success, error_message, sent_at)
VALUES
  (1, NOW() - INTERVAL '2 hour',   NOW() - INTERVAL '2 hour',   0, 1, 'risk.triggered',  '{"riskEventId":"risk-002","level":"critical"}', 200, '{"ok":true}', 0, true,  '',                      NOW() - INTERVAL '2 hour'),
  (2, NOW() - INTERVAL '5 hour',   NOW() - INTERVAL '5 hour',   0, 1, 'risk.triggered',  '{"riskEventId":"risk-001","level":"high"}',     502, '',            3, false, 'upstream timeout (502)', NOW() - INTERVAL '5 hour'),
  (3, NOW() - INTERVAL '1 hour',   NOW() - INTERVAL '1 hour',   0, 2, 'segment.entered', '{"segmentId":2,"userId":1001}',                 200, '{"ok":true}', 0, true,  '',                      NOW() - INTERVAL '1 hour'),
  (4, NOW() - INTERVAL '30 minute',NOW() - INTERVAL '30 minute',0, 2, 'segment.entered', '{"segmentId":3,"userId":1002}',                 200, '{"ok":true}', 0, true,  '',                      NOW() - INTERVAL '30 minute')
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('uba_webhook_delivery_logs','id'), COALESCE((SELECT MAX(id) FROM uba_webhook_delivery_logs), 1));
