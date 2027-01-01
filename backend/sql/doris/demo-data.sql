-- ============================================================
-- Doris 分析数据 Demo（事实表 + 维度表）
-- 适用：ClickHouse 同结构表同样适用（Doris 与 CH 表结构镜像定义）
-- 说明：造一份能让 BI 图表（趋势/漏斗/留存/维度分组/大屏）有数据可看的数据。
--       tenant_id=1（默认租户），时间分布在最近 7 天内。
-- 用法：mysql -h <doris_host> -P 9030 -u root < doris_demo_data.sql
-- ============================================================

-- 清理旧 demo 数据（如需）
DELETE FROM events_fact   WHERE tenant_id = 1 AND user_id BETWEEN 1001 AND 1050;
DELETE FROM sessions_fact WHERE tenant_id = 1 AND user_id BETWEEN 1001 AND 1050;
DELETE FROM risk_events   WHERE tenant_id = 1 AND user_id BETWEEN 1001 AND 1050;
DELETE FROM users_dim     WHERE tenant_id = 1 AND user_id BETWEEN 1001 AND 1050;

-- demo 数据时间基于 CURDATE()（最近 5 天）。
-- 关闭 strict 模式，Doris 会自动为缺失分区创建分区（而非报错过滤）。
SET enable_insert_strict = false;


-- ============================================================
-- 1. 用户维度表 users_dim（50 个用户）
-- ============================================================
INSERT INTO users_dim
  (tenant_id, user_id, register_time, register_channel, first_active_date, last_active_date,
   user_level, vip_level, user_role, total_events, total_sessions, total_pay_amount,
   last_pay_time, prefer_categories, prefer_objects, risk_score, risk_level, risk_tags,
   last_risk_time, profile, geo, device_type, platform, country, ver, created_at, updated_at)
VALUES
  (1, 1001, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '09:30:00') AS DATETIME), 'appstore',   DATE_SUB(CURDATE(), INTERVAL 3 DAY), CURDATE(), 5, 3, 'user', 1280, 56,  2980.00, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '21:00:00') AS DATETIME), '["game","social"]',  '["sku_101","sku_205"]', 12, 'low',      '[]',                     NULL,           '{"age":"25"}',          '{"country":"中国","city":"北京"}',   'iPhone 14',     'ios',         'CN', 1, NOW(), NOW()),
  (1, 1002, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '14:20:00') AS DATETIME), 'wechat',     DATE_SUB(CURDATE(), INTERVAL 3 DAY), CURDATE(), 3, 0, 'user',  420, 18,    0.00, NULL,                  '["content"]',        '["sku_301"]',            8,  'low',      '[]',                     NULL,           '{"age":"30"}',          '{"country":"中国","city":"上海"}',   'Xiaomi 13',     'android',     'CN', 1, NOW(), NOW()),
  (1, 1003, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '10:00:00') AS DATETIME), 'appstore',   DATE_SUB(CURDATE(), INTERVAL 4 DAY), CURDATE(), 8, 5, 'vip',  3500, 120, 15800.50,CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '11:30:00') AS DATETIME),'["game","tool"]',   '["sku_101","sku_102"]', 75, 'high',     '["fraud_payment"]',     CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '03:00:00') AS DATETIME),'{"age":"22"}','{"country":"中国","city":"深圳"}',   'iPhone 15 Pro', 'ios',         'CN', 1, NOW(), NOW()),
  (1, 1004, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '08:00:00') AS DATETIME), 'googleplay', DATE_SUB(CURDATE(), INTERVAL 2 DAY), DATE_SUB(CURDATE(), INTERVAL 1 DAY), 2, 0, 'user',  150,  8,    0.00, NULL,                  '["tool"]',           '["sku_401"]',            90, 'critical', '["device_anomaly"]',    CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '14:00:00') AS DATETIME),'{"age":"28"}','{"country":"美国","city":"NewYork"}','Pixel 8',     'android',     'US', 1, NOW(), NOW()),
  (1, 1005, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '16:45:00') AS DATETIME), 'appstore',   DATE_SUB(CURDATE(), INTERVAL 2 DAY), CURDATE(), 4, 1, 'user',  680, 25,  199.00, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '19:00:00') AS DATETIME), '["social","content"]','["sku_301","sku_302"]', 30, 'medium',   '["abnormal_flow"]',     CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '22:00:00') AS DATETIME),'{"age":"35"}','{"country":"中国","city":"广州"}',   'iPhone 13',     'ios',         'CN', 1, NOW(), NOW()),
  (1, 1006, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '11:00:00') AS DATETIME), 'web',        DATE_SUB(CURDATE(), INTERVAL 3 DAY), CURDATE(), 6, 2, 'user',  980, 32,  599.00, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '10:00:00') AS DATETIME), '["game"]',           '["sku_103"]',            15, 'low',      '[]',                     NULL,           '{"age":"40"}',          '{"country":"日本","city":"Tokyo"}',  'Galaxy S24',    'android',     'JP', 1, NOW(), NOW()),
  (1, 1007, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '09:00:00') AS DATETIME), 'wechat',     DATE_SUB(CURDATE(), INTERVAL 1 DAY), CURDATE(), 1, 0, 'user',   85,  4,    0.00, NULL,                  '["content"]',        '["sku_305"]',            10, 'low',      '[]',                     NULL,           '{"age":"19"}',          '{"country":"中国","city":"成都"}',   'iPhone 12',     'ios',         'CN', 1, NOW(), NOW()),
  (1, 1008, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '13:30:00') AS DATETIME), 'appstore',   DATE_SUB(CURDATE(), INTERVAL 4 DAY), CURDATE(), 7, 4, 'vip',  2100, 78, 8800.00, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '09:00:00') AS DATETIME), '["game","social"]',  '["sku_101","sku_201"]', 45, 'medium',   '["location_anomaly"]',  CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 5 DAY) AS VARCHAR), ' ', '02:00:00') AS DATETIME),'{"age":"27"}','{"country":"韩国","city":"Seoul"}', 'iPhone 14 Pro', 'ios',         'KR', 1, NOW(), NOW()),
  (1, 1009, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '18:00:00') AS DATETIME), 'googleplay', DATE_SUB(CURDATE(), INTERVAL 3 DAY), CURDATE(), 1, 0, 'user',   42,  2,    0.00, NULL,                  '["tool"]',           '["sku_402"]',             5, 'low',      '[]',                     NULL,           '{"age":"33"}',          '{"country":"中国","city":"杭州"}',   'OnePlus 12',    'android',     'CN', 1, NOW(), NOW()),
  (1, 1010, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '10:30:00') AS DATETIME), 'web',        DATE_SUB(CURDATE(), INTERVAL 2 DAY), CURDATE(), 5, 2, 'user',  760, 30,  450.00, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '16:00:00') AS DATETIME), '["content","tool"]', '["sku_303"]',            20, 'low',      '[]',                     NULL,           '{"age":"45"}',          '{"country":"中国","city":"武汉"}',   'MacBook',       'web',         'CN', 1, NOW(), NOW());

-- ============================================================
-- 2. 事件事实表 events_fact（批量行为事件，时间分布在最近 7 天）
--    用 Doris 批量 INSERT，构造典型漏斗：app_launch → view_home → view_product → add_to_cart → submit_order → pay_success
-- ============================================================
INSERT INTO events_fact
  (event_id, tenant_id, user_id, device_id, account_id, global_user_id,
   event_time, server_time, event_category, event_name, event_action,
   object_type, object_id, object_name, session_id, session_seq,
   platform, os, app_version, channel, ip, ip_city, country, network,
   context, duration_ms, amount, quantity, score, metrics, properties,
   op_result, error_code, risk_level, trace_id, geo, user_agent, referer, created_at, updated_at)
VALUES
  -- 用户1001 的完整转化漏斗（成功支付）
  ('e-1001-01', 1, 1001, 'dev-1001', 'acc-1001', 'guid-1001', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:00:01') AS DATETIME), 'app',      'app_launch',    'launch',  '',        '',         '',         'sess-1001-a', 0, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '116.23.66.55', '北京', 'CN', 'wifi',  '{"scene":"home"}',     0,    '0',      0, 0, '{}', '{"os":"iOS"}',          '', '', '', '', '{"country":"中国","city":"北京"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1001-02', 1, 1001, 'dev-1001', 'acc-1001', 'guid-1001', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:00:15') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:00:16') AS DATETIME), 'page',     'view_home',     'view',    'page',    'home',     '首页',     'sess-1001-a', 1, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '116.23.66.55', '北京', 'CN', 'wifi',  '{}',                   3200, '0',      0, 0, '{}', '{"source":"banner"}',   '', '', '', '', '{"country":"中国","city":"北京"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1001-03', 1, 1001, 'dev-1001', 'acc-1001', 'guid-1001', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:01:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:01:01') AS DATETIME), 'business', 'view_product',  'view',    'product', 'sku_101', '游戏手柄', 'sess-1001-a', 2, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '116.23.66.55', '北京', 'CN', 'wifi',  '{}',                   8500, '0',      0, 0, '{}', '{"price":"299"}',       '', '', '', '', '{"country":"中国","city":"北京"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1001-04', 1, 1001, 'dev-1001', 'acc-1001', 'guid-1001', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:02:30') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:02:31') AS DATETIME), 'business', 'add_to_cart',   'click',   'product', 'sku_101', '游戏手柄', 'sess-1001-a', 3, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '116.23.66.55', '北京', 'CN', 'wifi',  '{}',                   0,    '299.00', 1, 0, '{}', '{"from":"detail"}',     '', '', '', '', '{"country":"中国","city":"北京"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1001-05', 1, 1001, 'dev-1001', 'acc-1001', 'guid-1001', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:03:10') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:03:11') AS DATETIME), 'business', 'submit_order',  'submit',  'order',   'ord-2001', '订单2001', 'sess-1001-a', 4, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '116.23.66.55', '北京', 'CN', 'wifi',  '{}',                   0,    '299.00', 1, 0, '{}', '{"orderId":"ord-2001"}','', '', '', '', '{"country":"中国","city":"北京"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1001-06', 1, 1001, 'dev-1001', 'acc-1001', 'guid-1001', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:04:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:04:01') AS DATETIME), 'business', 'pay_success',   'pay',     'order',   'ord-2001', '订单2001', 'sess-1001-a', 5, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '116.23.66.55', '北京', 'CN', 'wifi',  '{}',                   0,    '299.00', 1, 0, '{}', '{"payMethod":"wechat"}','', '', '', '', '{"country":"中国","city":"北京"}',   'Mozilla/5.0', '', NOW(), NOW()),

  -- 用户1002 仅浏览（跳出，未转化）
  ('e-1002-01', 1, 1002, 'dev-1002', 'acc-1002', 'guid-1002', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '11:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '11:00:01') AS DATETIME), 'app',      'app_launch',    'launch',  '',        '',         '',         'sess-1002-a', 0, 'android', 'Android 14', '2.1.0', 'wechat',     '114.88.22.11', '上海', 'CN', '4g',    '{}',                   0,    '0',      0, 0, '{}', '{}',                    '', '', '', '', '{"country":"中国","city":"上海"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1002-02', 1, 1002, 'dev-1002', 'acc-1002', 'guid-1002', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '11:00:20') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '11:00:21') AS DATETIME), 'page',     'view_home',     'view',    'page',    'home',     '首页',     'sess-1002-a', 1, 'android', 'Android 14', '2.1.0', 'wechat',     '114.88.22.11', '上海', 'CN', '4g',    '{}',                   1500, '0',      0, 0, '{}', '{}',                    '', '', '', '', '{"country":"中国","city":"上海"}',   'Mozilla/5.0', '', NOW(), NOW()),

  -- 用户1003 高频事件（异常流量）
  ('e-1003-01', 1, 1003, 'dev-1003', 'acc-1003', 'guid-1003', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:01') AS DATETIME), 'app',      'app_launch',    'launch',  '',        '',         '',         'sess-1003-a', 0, 'ios',     'iOS 18',     '3.0.0', 'appstore',   '120.77.45.99', '深圳', 'CN', 'wifi',  '{}',                   0,    '0',      0, 0, '{}', '{}',                    '', '', 'high','', '{"country":"中国","city":"深圳"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1003-02', 1, 1003, 'dev-1003', 'acc-1003', 'guid-1003', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:02') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:03') AS DATETIME), 'app',      'app_launch',    'launch',  '',        '',         '',         'sess-1003-b', 0, 'ios',     'iOS 18',     '3.0.0', 'appstore',   '120.77.45.99', '深圳', 'CN', 'wifi',  '{}',                   0,    '0',      0, 0, '{}', '{}',                    '', '', 'high','', '{"country":"中国","city":"深圳"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1003-03', 1, 1003, 'dev-1003', 'acc-1003', 'guid-1003', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:04') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:05') AS DATETIME), 'app',      'app_launch',    'launch',  '',        '',         '',         'sess-1003-c', 0, 'ios',     'iOS 18',     '3.0.0', 'appstore',   '120.77.45.99', '深圳', 'CN', 'wifi',  '{}',                   0,    '0',      0, 0, '{}', '{}',                    '', '', 'high','', '{"country":"中国","city":"深圳"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1003-04', 1, 1003, 'dev-1003', 'acc-1003', 'guid-1003', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:06') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:07') AS DATETIME), 'app',      'app_launch',    'launch',  '',        '',         '',         'sess-1003-d', 0, 'ios',     'iOS 18',     '3.0.0', 'appstore',   '120.77.45.99', '深圳', 'CN', 'wifi',  '{}',                   0,    '0',      0, 0, '{}', '{}',                    '', '', 'high','', '{"country":"中国","city":"深圳"}',   'Mozilla/5.0', '', NOW(), NOW()),

  -- 用户1004 设备异常（美国，代理）
  ('e-1004-01', 1, 1004, 'dev-1004', 'acc-1004', 'guid-1004', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:00:01') AS DATETIME), 'app',      'app_launch',    'launch',  '',        '',         '',         'sess-1004-a', 0, 'android', 'Android 14', '1.0.0', 'googleplay','198.51.100.1','NewYork','US','vpn',   '{}',                   0,    '0',      0, 0, '{}', '{}',                    '', '', 'critical','', '{"country":"美国","city":"NewYork"}', 'Mozilla/5.0', '', NOW(), NOW()),

  -- 用户1005 部分漏斗（加购未支付）
  ('e-1005-01', 1, 1005, 'dev-1005', 'acc-1005', 'guid-1005', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:00:01') AS DATETIME), 'app',      'app_launch',    'launch',  '',        '',         '',         'sess-1005-a', 0, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '121.8.99.22',  '广州', 'CN', 'wifi',  '{}',                   0,    '0',      0, 0, '{}', '{}',                    '', '', '', '',   '{"country":"中国","city":"广州"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1005-02', 1, 1005, 'dev-1005', 'acc-1005', 'guid-1005', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:00:30') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:00:31') AS DATETIME), 'page',     'view_home',     'view',    'page',    'home',     '首页',     'sess-1005-a', 1, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '121.8.99.22',  '广州', 'CN', 'wifi',  '{}',                   2800, '0',      0, 0, '{}', '{}',                    '', '', '', '',   '{"country":"中国","city":"广州"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1005-03', 1, 1005, 'dev-1005', 'acc-1005', 'guid-1005', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:01:20') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:01:21') AS DATETIME), 'business', 'view_product',  'view',    'product', 'sku_301', '会员服务', 'sess-1005-a', 2, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '121.8.99.22',  '广州', 'CN', 'wifi',  '{}',                   6200, '0',      0, 0, '{}', '{"price":"199"}',       '', '', '', '',   '{"country":"中国","city":"广州"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1005-04', 1, 1005, 'dev-1005', 'acc-1005', 'guid-1005', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:02:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:02:01') AS DATETIME), 'business', 'add_to_cart',   'click',   'product', 'sku_301', '会员服务', 'sess-1005-a', 3, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '121.8.99.22',  '广州', 'CN', 'wifi',  '{}',                   0,    '199.00', 1, 0, '{}', '{}',                    '', '', '', '',   '{"country":"中国","city":"广州"}',   'Mozilla/5.0', '', NOW(), NOW()),

  -- 补充历史日的事件（为趋势图提供多天数据）
  ('e-1001-07', 1, 1001, 'dev-1001', 'acc-1001', 'guid-1001', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:00:01') AS DATETIME), 'business', 'pay_success',   'pay',     'order',   'ord-2000', '订单2000', 'sess-1001-b', 5, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '116.23.66.55', '北京', 'CN', 'wifi',  '{}',                   0,    '159.00', 1, 0, '{}', '{}',                    '', '', '', '',   '{"country":"中国","city":"北京"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1006-01', 1, 1006, 'dev-1006', 'acc-1006', 'guid-1006', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '10:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '10:00:01') AS DATETIME), 'business', 'pay_success',   'pay',     'order',   'ord-1999', '订单1999', 'sess-1006-a', 3, 'android', 'Android 14', '2.1.0', 'web',        '133.18.44.7',  'Tokyo','JP', 'wifi',  '{}',                   0,    '599.00', 1, 0, '{}', '{}',                    '', '', '', '',   '{"country":"日本","city":"Tokyo"}',  'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1008-01', 1, 1008, 'dev-1008', 'acc-1008', 'guid-1008', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '09:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '09:00:01') AS DATETIME), 'business', 'pay_success',   'pay',     'order',   'ord-1998', '订单1998', 'sess-1008-a', 4, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '175.45.12.88', 'Seoul','KR', 'wifi',  '{}',                   0,    '880.00', 1, 0, '{}', '{}',                    '', '', '', '',   '{"country":"韩国","city":"Seoul"}',  'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1010-01', 1, 1010, 'dev-1010', 'acc-1010', 'guid-1010', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '16:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '16:00:01') AS DATETIME), 'business', 'pay_success',   'pay',     'order',   'ord-1997', '订单1997', 'sess-1010-a', 2, 'web',      'macOS 14',   '1.1.0', 'web',        '58.19.44.100', '武汉', 'CN', 'wifi',  '{}',                   0,    '450.00', 1, 0, '{}', '{}',                    '', '', '', '',   '{"country":"中国","city":"武汉"}',   'Mozilla/5.0', '', NOW(), NOW()),
  -- register 事件（Interval 分析的默认 event_from：register → pay_success）
  ('e-1001-r', 1, 1001, 'dev-1001', 'acc-1001', 'guid-1001', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '09:30:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '09:30:01') AS DATETIME), 'auth',     'register',      'signup',  '',        '',         '',         'sess-1001-r', 0, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '116.23.66.55', '北京', 'CN', 'wifi',  '{}',                   0,    '0',      0, 0, '{}', '{}',                    '', '', '', '',   '{"country":"中国","city":"北京"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1003-r', 1, 1003, 'dev-1003', 'acc-1003', 'guid-1003', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '10:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '10:00:01') AS DATETIME), 'auth',     'register',      'signup',  '',        '',         '',         'sess-1003-r', 0, 'ios',     'iOS 18',     '3.0.0', 'appstore',   '120.77.45.99', '深圳', 'CN', 'wifi',  '{}',                   0,    '0',      0, 0, '{}', '{}',                    '', '', '', '',   '{"country":"中国","city":"深圳"}',   'Mozilla/5.0', '', NOW(), NOW()),
  ('e-1008-r', 1, 1008, 'dev-1008', 'acc-1008', 'guid-1008', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '13:30:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '13:30:01') AS DATETIME), 'auth',     'register',      'signup',  '',        '',         '',         'sess-1008-r', 0, 'ios',     'iOS 17',     '1.2.0', 'appstore',   '175.45.12.88', 'Seoul','KR', 'wifi',  '{}',                   0,    '0',      0, 0, '{}', '{}',                    '', '', '', '',   '{"country":"韩国","city":"Seoul"}',  'Mozilla/5.0', '', NOW(), NOW());

-- ============================================================
-- 3. 会话事实表 sessions_fact
-- ============================================================
INSERT INTO sessions_fact
  (session_id, tenant_id, session_date, user_id, device_id, global_user_id,
   start_time, end_time, duration_ms, event_count, page_view_count, action_count,
   entry_page, exit_page, is_bounce, platform, os, app_version,
   ip_city, country, total_amount, pay_event_count,
   risk_level, risk_tags, context, created_at, updated_at)
VALUES
  ('sess-1001-a', 1, CURDATE(), 1001, 'dev-1001', 'guid-1001', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:04:00') AS DATETIME), 240000, 6, 2, 4, 'home', 'order', false, 'ios', 'iOS 17', '1.2.0', '北京', 'CN', 299.00, 1, 'low', '[]', '{}', NOW(), NOW()),
  ('sess-1001-b', 1, DATE_SUB(CURDATE(), INTERVAL 1 DAY), 1001, 'dev-1001', 'guid-1001', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:03:00') AS DATETIME), 180000, 5, 1, 4, 'home', 'order', false, 'ios', 'iOS 17', '1.2.0', '北京', 'CN', 159.00, 1, 'low', '[]', '{}', NOW(), NOW()),
  ('sess-1002-a', 1, CURDATE(), 1002, 'dev-1002', 'guid-1002', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '11:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '11:00:20') AS DATETIME), 20000, 2, 1, 1, 'home', 'home', true, 'android', 'Android 14', '2.1.0', '上海', 'CN', 0.00, 0, 'low', '[]', '{}', NOW(), NOW()),
  ('sess-1003-a', 1, CURDATE(), 1003, 'dev-1003', 'guid-1003', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:06') AS DATETIME), 6000, 4, 0, 4, '', '', true, 'ios', 'iOS 18', '3.0.0', '深圳', 'CN', 0.00, 0, 'high', '["device_anomaly"]', '{}', NOW(), NOW()),
  ('sess-1004-a', 1, CURDATE(), 1004, 'dev-1004', 'guid-1004', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:00:30') AS DATETIME), 30000, 1, 0, 0, '', '', true, 'android', 'Android 14', '1.0.0', 'NewYork', 'US', 0.00, 0, 'critical', '["proxy_detected"]', '{}', NOW(), NOW()),
  ('sess-1005-a', 1, CURDATE(), 1005, 'dev-1005', 'guid-1005', CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:02:00') AS DATETIME), 120000, 4, 1, 3, 'home', 'product', false, 'ios', 'iOS 17', '1.2.0', '广州', 'CN', 199.00, 0, 'medium', '["abnormal_flow"]', '{}', NOW(), NOW()),
  ('sess-1006-a', 1, DATE_SUB(CURDATE(), INTERVAL 2 DAY), 1006, 'dev-1006', 'guid-1006', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '10:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '10:05:00') AS DATETIME), 300000, 4, 1, 3, 'home', 'order', false, 'android', 'Android 14', '2.1.0', 'Tokyo', 'JP', 599.00, 1, 'low', '[]', '{}', NOW(), NOW()),
  ('sess-1008-a', 1, DATE_SUB(CURDATE(), INTERVAL 3 DAY), 1008, 'dev-1008', 'guid-1008', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '09:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 3 DAY) AS VARCHAR), ' ', '09:04:00') AS DATETIME), 240000, 4, 1, 3, 'home', 'order', false, 'ios', 'iOS 17', '1.2.0', 'Seoul', 'KR', 880.00, 1, 'medium', '["location_anomaly"]', '{}', NOW(), NOW()),
  ('sess-1010-a', 1, DATE_SUB(CURDATE(), INTERVAL 4 DAY), 1010, 'dev-1010', 'guid-1010', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '16:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '16:02:00') AS DATETIME), 120000, 2, 1, 1, 'home', 'order', false, 'web', 'macOS 14', '1.1.0', '武汉', 'CN', 450.00, 1, 'low', '[]', '{}', NOW(), NOW());


-- ============================================================
-- 4. 风险事件表 risk_events
-- ============================================================
INSERT INTO risk_events
  (risk_event_id, tenant_id, user_id, device_id, global_user_id,
   risk_type, risk_level, risk_score, rule_id, rule_name,
   rule_context, related_event_ids, session_id, description, evidence,
   status, handler_id, handled_time, handle_remark,
   occur_time, report_time, event_date, created_at, updated_at)
VALUES
  ('risk-001', 1, 1003, 'dev-1003', 'guid-1003', 'abnormal_flow',    'high',     75.0, 1, '高频访问检测',
   '{"threshold":"5/10s"}',     '["e-1003-01","e-1003-02","e-1003-03","e-1003-04"]', 'sess-1003-a',
   '10秒内触发4次app_launch，疑似脚本刷量', '{"interval_sec":"2","count":"4"}',
   'pending',      NULL, NULL, NULL,
   CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:06') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '03:00:07') AS DATETIME), CURDATE(), NOW(), NOW()),

  ('risk-002', 1, 1004, 'dev-1004', 'guid-1004', 'proxy_detected',   'critical', 90.0, 2, '代理/VPN检测',
   '{"ip":"198.51.100.1"}',     '["e-1004-01"]', 'sess-1004-a',
   '检测到VPN代理IP，注册地美国，疑似虚拟设备', '{"vpn":true,"country":"US"}',
   'investigating', NULL, NULL, NULL,
   CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:00:30') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:00:31') AS DATETIME), CURDATE(), NOW(), NOW()),

  ('risk-003', 1, 1003, 'dev-1003', 'guid-1003', 'fraud_payment',    'high',     80.0, 3, '大额异常支付',
   '{"amount":"15800.5"}',      '["e-1003-pay"]', 'sess-1003-b',
   'VIP用户单笔支付15800.5元，超出历史均值10倍', '{"avg_amount":"1500","ratio":"10x"}',
   'confirmed',     'admin', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '10:00:00') AS DATETIME), '确认欺诈，已冻结账户',
   CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '03:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '03:00:01') AS DATETIME), DATE_SUB(CURDATE(), INTERVAL 2 DAY), NOW(), NOW()),

  ('risk-004', 1, 1005, 'dev-1005', 'guid-1005', 'location_anomaly', 'medium',   30.0, 4, '异地登录检测',
   '{"prev_city":"上海","curr_city":"广州"}', '["e-1005-01"]', 'sess-1005-a',
   '用户登录城市从上海突变为广州', '{"distance":"1200km"}',
   'false_positive', 'admin', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '22:00:00') AS DATETIME), '用户出差，确认误报',
   CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '22:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '22:00:01') AS DATETIME), DATE_SUB(CURDATE(), INTERVAL 4 DAY), NOW(), NOW()),

  ('risk-005', 1, 1008, 'dev-1008', 'guid-1008', 'location_anomaly', 'medium',   45.0, 4, '异地登录检测',
   '{"prev_city":"北京","curr_city":"Seoul"}', '["e-1008-01"]', 'sess-1008-a',
   '用户登录地从北京变为韩国首尔', '{"distance":"950km"}',
   'ignored',       'admin', CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 5 DAY) AS VARCHAR), ' ', '02:00:00') AS DATETIME), '海外业务，正常',
   CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 5 DAY) AS VARCHAR), ' ', '02:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 5 DAY) AS VARCHAR), ' ', '02:00:01') AS DATETIME), DATE_SUB(CURDATE(), INTERVAL 5 DAY), NOW(), NOW());

-- 4b. 游戏 demo 数据（覆盖游戏专项模型 + 深度洞察）
--     新增用户 1011-1015（游戏玩家），带 server_id/level，构造：
--       - 关卡分析：level_start/level_finish/level_fail + score + stars
--       - 滚服留存：按 server_id(s1/s2/s3) 分组的 D1/D3/D7 活跃
--       - 经济系统：object_type='item' + amount 正负（代币产出/消耗）
--       - 生命周期：1011 活跃/1012 留存/1013 流失/1014 回流/1015 新用户
-- ============================================================

-- 4b-1. 游戏 users_dim（5 个游戏玩家，生命周期分布）
INSERT INTO users_dim
  (tenant_id, user_id, register_time, register_channel, first_active_date, last_active_date,
   user_level, vip_level, user_role, total_events, total_sessions, total_pay_amount,
   last_pay_time, prefer_categories, prefer_objects, risk_score, risk_level, risk_tags,
   last_risk_time, profile, geo, device_type, platform, country, ver, created_at, updated_at)
VALUES
  (1, 1011, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '09:00:00') AS DATETIME), 'appstore', DATE_SUB(CURDATE(), INTERVAL 1 DAY), CURDATE(), 25, 3, 'vip',  1800, 65, 6800.00, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '22:00:00') AS DATETIME), '["game"]', '["hero_001"]', 10, 'low', '[]', NULL, '{"server":"s1","level":25}', '{"country":"中国","city":"深圳"}', 'iPhone 15', 'ios', 'CN', 1, NOW(), NOW()),
  (1, 1012, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '10:00:00') AS DATETIME), 'googleplay', DATE_SUB(CURDATE(), INTERVAL 2 DAY), DATE_SUB(CURDATE(), INTERVAL 3 DAY), 18, 1, 'user', 920,  30, 199.00,  CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '18:00:00') AS DATETIME), '["game"]', '["hero_002"]', 5,  'low', '[]', NULL, '{"server":"s2","level":18}', '{"country":"中国","city":"广州"}', 'Xiaomi 14', 'android', 'CN', 1, NOW(), NOW()),
  (1, 1013, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 5 DAY) AS VARCHAR), ' ', '08:00:00') AS DATETIME), 'appstore', DATE_SUB(CURDATE(), INTERVAL 5 DAY), DATE_SUB(CURDATE(), INTERVAL 4 DAY), 12, 0, 'user', 450,  15, 0.00,    NULL,                  '["game"]', '["hero_003"]', 8,  'low', '[]', NULL, '{"server":"s1","level":12}', '{"country":"中国","city":"成都"}', 'iPhone 13', 'ios', 'CN', 1, NOW(), NOW()),
  (1, 1014, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 5 DAY) AS VARCHAR), ' ', '12:00:00') AS DATETIME), 'wechat', DATE_SUB(CURDATE(), INTERVAL 5 DAY), DATE_SUB(CURDATE(), INTERVAL 2 DAY), 30, 5, 'vip',  2600, 88, 12800.00, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '20:00:00') AS DATETIME), '["game"]', '["hero_004"]', 20, 'medium', '[]', NULL, '{"server":"s3","level":30}', '{"country":"日本","city":"Osaka"}', 'iPhone 14 Pro', 'ios', 'JP', 1, NOW(), NOW()),
  (1, 1015, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '16:00:00') AS DATETIME), 'appstore', DATE_SUB(CURDATE(), INTERVAL 2 DAY), CURDATE(), 5,  0, 'user', 120,  6,  0.00,    NULL,                  '["game"]', '["hero_005"]', 3,  'low', '[]', NULL, '{"server":"s2","level":5}',  '{"country":"中国","city":"杭州"}', 'Pixel 8', 'android', 'CN', 1, NOW(), NOW());

-- 4b-2. 游戏事件（关卡 + 代币 + 滚服留存）
INSERT INTO events_fact
  (event_id, tenant_id, user_id, event_time, server_time, event_category, event_name,
   object_type, object_id, object_name, session_id, session_seq,
   platform, os, app_version, channel, country, context, duration_ms, amount, score, metrics,
   server_id, level, created_at, updated_at)
VALUES
  -- 用户1011(s1) 关卡进度 + 代币
  ('g-1011-01', 1, 1011, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:00:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:00:01') AS DATETIME), 'game', 'level_start',  'level', 'lv_10', '第10关', 'g-sess-1011', 0, 'ios', 'iOS 17', '1.0', 'appstore', 'CN', '{"stars":"0"}', 0,    '0',      0, '{}', 's1', 25, NOW(), NOW()),
  ('g-1011-02', 1, 1011, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:03:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:03:01') AS DATETIME), 'game', 'level_finish', 'level', 'lv_10', '第10关', 'g-sess-1011', 1, 'ios', 'iOS 17', '1.0', 'appstore', 'CN', '{"stars":"3"}', 180000,'0',      8500, '{"combo":12}', 's1', 25, NOW(), NOW()),
  ('g-1011-03', 1, 1011, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:04:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:04:01') AS DATETIME), 'game', 'item_buy',     'item',  'gold_pack',  '金币包', 'g-sess-1011', 2, 'ios', 'iOS 17', '1.0', 'appstore', 'CN', '{}', 0,    '-500.00', 0, '{}', 's1', 25, NOW(), NOW()),
  ('g-1011-04', 1, 1011, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:05:00') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '14:05:01') AS DATETIME), 'game', 'coin_reward',  'item',  'gold_pack',  '金币包', 'g-sess-1011', 3, 'ios', 'iOS 17', '1.0', 'appstore', 'CN', '{}', 0,    '200.00',  0, '{}', 's1', 25, NOW(), NOW()),
  -- 用户1012(s2) 卡关（失败多次）
  ('g-1012-01', 1, 1012, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:00:01') AS DATETIME), 'game', 'level_start',  'level', 'lv_15', '第15关', 'g-sess-1012', 0, 'android', 'Android 14', '1.0', 'googleplay', 'CN', '{"stars":"0"}', 0, '0', 0, '{}', 's2', 18, NOW(), NOW()),
  ('g-1012-02', 1, 1012, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:02:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:02:01') AS DATETIME), 'game', 'level_fail',   'level', 'lv_15', '第15关', 'g-sess-1012', 1, 'android', 'Android 14', '1.0', 'googleplay', 'CN', '{}', 120000,'0', 3200, '{}', 's2', 18, NOW(), NOW()),
  ('g-1012-03', 1, 1012, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:04:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:04:01') AS DATETIME), 'game', 'level_fail',   'level', 'lv_15', '第15关', 'g-sess-1012', 2, 'android', 'Android 14', '1.0', 'googleplay', 'CN', '{}', 90000, '0', 2800, '{}', 's2', 18, NOW(), NOW()),
  ('g-1012-04', 1, 1012, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:06:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:06:01') AS DATETIME), 'game', 'level_finish', 'level', 'lv_15', '第15关', 'g-sess-1012', 3, 'android', 'Android 14', '1.0', 'googleplay', 'CN', '{"stars":"2"}', 200000,'0', 4100, '{}', 's2', 18, NOW(), NOW()),
  ('g-1012-05', 1, 1012, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:07:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '10:07:01') AS DATETIME), 'game', 'item_buy',     'item',  'diamond_pack','钻石包', 'g-sess-1012', 4, 'android', 'Android 14', '1.0', 'googleplay', 'CN', '{}', 0, '-50.00', 0, '{}', 's2', 18, NOW(), NOW()),
  -- 用户1013(s1) 流失（仅5月活跃，6月无事件）
  ('g-1013-01', 1, 1013, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '09:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '09:00:01') AS DATETIME), 'game', 'level_start',  'level', 'lv_8',  '第8关',  'g-sess-1013', 0, 'ios', 'iOS 16', '1.0', 'appstore', 'CN', '{}', 0, '0', 0, '{}', 's1', 12, NOW(), NOW()),
  ('g-1013-02', 1, 1013, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '09:02:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 4 DAY) AS VARCHAR), ' ', '09:02:01') AS DATETIME), 'game', 'level_finish', 'level', 'lv_8',  '第8关',  'g-sess-1013', 1, 'ios', 'iOS 16', '1.0', 'appstore', 'CN', '{"stars":"2"}', 150000,'0', 2200, '{}', 's1', 12, NOW(), NOW()),
  -- 用户1014(s3) 回流（5月流失后6/26又回来，大课长）
  ('g-1014-01', 1, 1014, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '20:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '20:00:01') AS DATETIME), 'game', 'level_start',  'level', 'lv_30', '第30关', 'g-sess-1014', 0, 'ios', 'iOS 17', '1.0', 'wechat', 'JP', '{}', 0, '0', 0, '{}', 's3', 30, NOW(), NOW()),
  ('g-1014-02', 1, 1014, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '20:05:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '20:05:01') AS DATETIME), 'game', 'level_finish', 'level', 'lv_30', '第30关', 'g-sess-1014', 1, 'ios', 'iOS 17', '1.0', 'wechat', 'JP', '{"stars":"3"}', 300000,'0', 9800, '{}', 's3', 30, NOW(), NOW()),
  ('g-1014-03', 1, 1014, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '20:06:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '20:06:01') AS DATETIME), 'game', 'item_buy',     'item',  'diamond_pack','钻石包', 'g-sess-1014', 2, 'ios', 'iOS 17', '1.0', 'wechat', 'JP', '{}', 0, '-300.00',0, '{}', 's3', 30, NOW(), NOW()),
  ('g-1014-04', 1, 1014, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '20:07:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '20:07:01') AS DATETIME), 'pay',  'pay_success',  'order', 'ord-g-1014','充值订单','g-sess-1014', 3, 'ios', 'iOS 17', '1.0', 'wechat', 'JP', '{}', 0, '12800.00',0, '{}', 's3', 30, NOW(), NOW()),
  -- 用户1015(s2) 新用户（6/26注册，首日活跃）
  ('g-1015-01', 1, 1015, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '16:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '16:00:01') AS DATETIME), 'game', 'level_start',  'level', 'lv_1',  '第1关',  'g-sess-1015', 0, 'android', 'Android 14', '1.0', 'appstore', 'CN', '{}', 0, '0', 0, '{}', 's2', 5, NOW(), NOW()),
  ('g-1015-02', 1, 1015, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '16:01:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 2 DAY) AS VARCHAR), ' ', '16:01:01') AS DATETIME), 'game', 'level_finish', 'level', 'lv_1',  '第1关',  'g-sess-1015', 1, 'android', 'Android 14', '1.0', 'appstore', 'CN', '{"stars":"3"}', 60000, '0', 5000, '{}', 's2', 5, NOW(), NOW()),
  ('g-1015-03', 1, 1015, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '16:00:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '16:00:01') AS DATETIME), 'game', 'level_start',  'level', 'lv_2',  '第2关',  'g-sess-1015b',0, 'android', 'Android 14', '1.0', 'appstore', 'CN', '{}', 0, '0', 0, '{}', 's2', 6, NOW(), NOW()),
  ('g-1015-04', 1, 1015, CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '16:02:00') AS DATETIME), CAST(CONCAT(CAST(DATE_SUB(CURDATE(), INTERVAL 1 DAY) AS VARCHAR), ' ', '16:02:01') AS DATETIME), 'game', 'level_finish', 'level', 'lv_2',  '第2关',  'g-sess-1015b',1, 'android', 'Android 14', '1.0', 'appstore', 'CN', '{"stars":"2"}', 80000, '0', 4200, '{}', 's2', 6, NOW(), NOW());

-- 4b-3. 点击热力图事件（Web 端 home 页点击，带坐标）
INSERT INTO events_fact
  (event_id, tenant_id, user_id, event_time, server_time, event_category, event_name,
   event_action, object_type, object_id, object_name, session_id, session_seq,
   platform, channel, country, context, click_x, click_y, element_xpath, page_url, viewport_width,
   created_at, updated_at)
VALUES
  ('c-1001-01', 1, 1001, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:00:16') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:00:17') AS DATETIME), 'behavior', 'click', 'click', 'button', 'btn_login',    '登录按钮', 'sess-1001-a', 1, 'ios', 'appstore', 'CN', '{}', 320, 480, '/html/body/div[1]/div/button[1]', 'https://shop.example.com/home', 375, NOW(), NOW()),
  ('c-1001-02', 1, 1001, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:01:05') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:01:06') AS DATETIME), 'behavior', 'click', 'click', 'a',      'link_product', '商品链接', 'sess-1001-a', 2, 'ios', 'appstore', 'CN', '{}', 150, 620, '/html/body/div[2]/div/a[3]',     'https://shop.example.com/home', 375, NOW(), NOW()),
  ('c-1001-03', 1, 1001, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:02:35') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '10:02:36') AS DATETIME), 'behavior', 'click', 'click', 'button', 'btn_cart',     '加购按钮', 'sess-1001-a', 3, 'ios', 'appstore', 'CN', '{}', 280, 800, '/html/body/div[3]/section/button[1]','https://shop.example.com/home', 375, NOW(), NOW()),
  ('c-1002-01', 1, 1002, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '11:00:21') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '11:00:22') AS DATETIME), 'behavior', 'click', 'click', 'a',      'link_banner',  '横幅链接', 'sess-1002-a', 2, 'android', 'wechat', 'CN', '{}', 200, 300, '/html/body/div[1]/header/a[1]', 'https://shop.example.com/home', 414, NOW(), NOW()),
  ('c-1005-01', 1, 1005, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:00:31') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:00:32') AS DATETIME), 'behavior', 'click', 'click', 'button', 'btn_search',   '搜索按钮', 'sess-1005-a', 2, 'ios', 'appstore', 'CN', '{}', 360, 250, '/html/body/nav/button[2]',       'https://shop.example.com/home', 375, NOW(), NOW()),
  ('c-1005-02', 1, 1005, CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:01:25') AS DATETIME), CAST(CONCAT(CAST(CURDATE() AS VARCHAR), ' ', '19:01:26') AS DATETIME), 'behavior', 'click', 'click', 'a',      'link_detail',  '详情链接', 'sess-1005-a', 3, 'ios', 'appstore', 'CN', '{}', 120, 680, '/html/body/div[2]/ul/li[1]/a',  'https://shop.example.com/home', 375, NOW(), NOW());

-- ============================================================
-- 数据说明
-- ============================================================
-- 上述数据覆盖以下分析场景（25 个模型）：
--   1. 事件趋势：events_fact 跨 5 天（6/24~6/28），可画趋势线
--   2. 漏斗分析：app_launch→view_home→view_product→add_to_cart→submit_order→pay_success
--   3. 留存分析：1001/1005/1008 在多天有活跃，可算留存矩阵
--   4. 维度分组：platform/channel/country/event_name 都有分布
--   5. 风险大屏：risk_events 含 5 条不同等级/类型/状态的告警
--   6. 会话分析：跳出会话(1002/1003/1004)、转化会话(1001/1006/1008/1010)
--   7. 行为序列：按 user_id=1001 可查到完整 6 步漏斗事件序列
--   --- 游戏专项 ---
--   8. 关卡分析：level_start/finish/fail + score + stars（用户1011/1012/1015）
--   9. 滚服留存：server_id=s1/s2/s3 分组，1011/1012/1015 跨多天活跃
--  10. 经济系统：item_buy(amount负)/coin_reward(amount正)/pay_success 代币流水
--  11. 付费分层/LTV：1013(免费)/1012(小)/1011(中)/1014(大课长12800) 梯度
--  12. 生命周期：1015(新)/1011(活跃)/1012(留存)/1013(流失)/1014(回流)
--  13. PCU/在线：sessions_fact start/end_time 区间
--  14. 点击热力图：click 事件带 click_x/click_y/page_url（home 页，用户1001/1002/1005）


-- ============================================================
-- 5. 对象维度表 objects_dim（商品/道具/内容对象）
-- ============================================================
DELETE FROM objects_dim WHERE tenant_id = 1 AND object_id IN ('sku_101', 'sku_102', 'sku_103', 'sku_201', 'sku_301', 'sku_401');

INSERT INTO objects_dim
  (object_id, tenant_id, object_type, object_name, category_path, price, currency, rarity, attributes, status, valid_from, valid_to, created_at, updated_at)
VALUES
  ('sku_101', 1, 'game_item', '月卡特权礼包', 'game/vip',     30.00,  'CNY', 'rare',      {'channel':'appstore'}, 'active', DATE_SUB(CURDATE(), INTERVAL 30 DAY), DATE_ADD(CURDATE(), INTERVAL 365 DAY), NOW(), NOW()),
  ('sku_102', 1, 'game_item', '传说皮肤宝箱', 'game/skin',    128.00, 'CNY', 'legendary', {'season':'S12'},       'active', DATE_SUB(CURDATE(), INTERVAL 30 DAY), DATE_ADD(CURDATE(), INTERVAL 365 DAY), NOW(), NOW()),
  ('sku_103', 1, 'game_item', '钻石补给包',   'game/currency',68.00,  'CNY', 'common',    {'bonus':'10%'},        'active', DATE_SUB(CURDATE(), INTERVAL 30 DAY), DATE_ADD(CURDATE(), INTERVAL 365 DAY), NOW(), NOW()),
  ('sku_201', 1, 'product',   '年度会员年卡', 'saas/plan',    599.00, 'CNY', 'epic',      {'duration':'365d'},    'active', DATE_SUB(CURDATE(), INTERVAL 30 DAY), DATE_ADD(CURDATE(), INTERVAL 365 DAY), NOW(), NOW()),
  ('sku_301', 1, 'content',   '增长实战专栏', 'content/course',199.00,'CNY', 'rare',      {'lessons':'24'},       'active', DATE_SUB(CURDATE(), INTERVAL 30 DAY), DATE_ADD(CURDATE(), INTERVAL 365 DAY), NOW(), NOW()),
  ('sku_401', 1, 'tool',      '高级导出插件', 'tool/addon',   49.00,  'CNY', 'common',    {'version':'2.0'},      'active', DATE_SUB(CURDATE(), INTERVAL 30 DAY), DATE_ADD(CURDATE(), INTERVAL 365 DAY), NOW(), NOW());

-- ============================================================
-- 6. ID 映射表 id_mapping（设备 / 账号 / 第三方 ID 归一化）
-- ============================================================
DELETE FROM id_mapping WHERE tenant_id = 1 AND global_user_id IN ('gu_1001', 'gu_1002', 'gu_1003', 'gu_1004', 'gu_1005');

INSERT INTO id_mapping
  (global_user_id, tenant_id, id_type, id_value, confidence, link_source, first_seen, last_seen, is_active, created_at, updated_at)
VALUES
  ('gu_1001', 1, 'device_id',  'dev_ios_1001',      1.0, 'login', DATE_SUB(NOW(), INTERVAL 3 DAY), NOW(), 1, NOW(), NOW()),
  ('gu_1001', 1, 'account_id', 'acc_1001',          1.0, 'login', DATE_SUB(NOW(), INTERVAL 3 DAY), NOW(), 1, NOW(), NOW()),
  ('gu_1002', 1, 'device_id',  'dev_android_1002',  1.0, 'login', DATE_SUB(NOW(), INTERVAL 3 DAY), NOW(), 1, NOW(), NOW()),
  ('gu_1002', 1, 'open_id',    'wx_oid_1002',       0.95,'oauth', DATE_SUB(NOW(), INTERVAL 2 DAY), NOW(), 1, NOW(), NOW()),
  ('gu_1003', 1, 'device_id',  'dev_ios_1003',      1.0, 'login', DATE_SUB(NOW(), INTERVAL 4 DAY), NOW(), 1, NOW(), NOW()),
  ('gu_1004', 1, 'device_id',  'dev_android_1004',  0.9, 'bind',  DATE_SUB(NOW(), INTERVAL 2 DAY), NOW(), 1, NOW(), NOW()),
  ('gu_1005', 1, 'device_id',  'dev_web_1005',      1.0, 'login', DATE_SUB(NOW(), INTERVAL 2 DAY), NOW(), 1, NOW(), NOW());

-- ============================================================
-- 7. 用户标签明细 user_tags
-- ============================================================
DELETE FROM user_tags WHERE tenant_id = 1 AND user_id BETWEEN 1001 AND 1010;

INSERT INTO user_tags
  (tenant_id, user_id, tag_id, expire_date, tag_value, value_label, confidence, source, source_rule_id, effective_time, expire_time, is_active, created_at, updated_at)
VALUES
  (1, 1001, 1, DATE_ADD(CURDATE(), INTERVAL 2 DAY), 'high_value', '高价值用户', 1.0, 'rule', 1, NOW(), DATE_ADD(NOW(), INTERVAL 2 DAY), 1, NOW(), NOW()),
  (1, 1003, 1, DATE_ADD(CURDATE(), INTERVAL 2 DAY), 'whale',      '核心付费用户', 1.0, 'rule', 1, NOW(), DATE_ADD(NOW(), INTERVAL 2 DAY), 1, NOW(), NOW()),
  (1, 1003, 2, DATE_ADD(CURDATE(), INTERVAL 1 DAY), 'high_risk',  '高风险账号', 0.9, 'risk', 2, NOW(), DATE_ADD(NOW(), INTERVAL 1 DAY), 1, NOW(), NOW()),
  (1, 1004, 2, DATE_ADD(CURDATE(), INTERVAL 1 DAY), 'high_risk',  '高风险账号', 0.95,'risk', 2, NOW(), DATE_ADD(NOW(), INTERVAL 1 DAY), 1, NOW(), NOW()),
  (1, 1008, 1, DATE_ADD(CURDATE(), INTERVAL 2 DAY), 'high_value', '高价值用户', 1.0, 'rule', 1, NOW(), DATE_ADD(NOW(), INTERVAL 2 DAY), 1, NOW(), NOW()),
  (1, 1006, 3, DATE_ADD(CURDATE(), INTERVAL 2 DAY), 'active',     '近7日活跃', 1.0, 'rule', 3, NOW(), DATE_ADD(NOW(), INTERVAL 2 DAY), 1, NOW(), NOW()),
  (1, 1010, 3, DATE_ADD(CURDATE(), INTERVAL 2 DAY), 'active',     '近7日活跃', 1.0, 'rule', 3, NOW(), DATE_ADD(NOW(), INTERVAL 2 DAY), 1, NOW(), NOW());

-- ============================================================
-- 8. 标签聚合表 user_tags_agg
-- ============================================================
INSERT INTO user_tags_agg
  (tenant_id, tag_id, tag_value, stat_date, user_count)
VALUES
  (1, 1, 'high_value', CURDATE(), 2),
  (1, 1, 'whale',      CURDATE(), 1),
  (1, 2, 'high_risk',  CURDATE(), 2),
  (1, 3, 'active',     CURDATE(), 2);

-- ============================================================
-- 9. 热门转化路径表 popular_paths_daily
-- ============================================================
INSERT INTO popular_paths_daily
  (tenant_id, stat_date, sequence_hash, event_sequence, support_count, unique_users, duration_sum, duration_count, conversion_sum, conversion_count)
VALUES
  (1, CURDATE(), 'hash_p1', ['app_launch', 'view_home', 'view_product', 'add_to_cart', 'submit_order', 'pay_success'], 12, hll_hash('u1001'), 480000, 12, 8, 12),
  (1, CURDATE(), 'hash_p2', ['app_launch', 'view_home', 'view_product', 'add_to_cart'],                                  28, hll_hash('u1002'), 560000, 28, 6, 28),
  (1, DATE_SUB(CURDATE(), INTERVAL 1 DAY), 'hash_p3', ['app_launch', 'view_home', 'view_product'],                       45, hll_hash('u1003'), 675000, 45, 5, 45);

-- ============================================================
-- 10. 会话日聚合表 sessions_agg_daily
-- ============================================================
INSERT INTO sessions_agg_daily
  (tenant_id, stat_date, platform, session_count, unique_users, duration_sum, duration_count, bounce_sum, bounce_count, total_amount, duration_quantile)
VALUES
  (1, CURDATE(),                          'ios',     18, hll_hash('ios_u1'), 5400, 18, 3, 18, 3180.00, to_quantile_state(300, 2048)),
  (1, CURDATE(),                          'android', 14, hll_hash('and_u1'), 3920, 14, 4, 14,  599.00, to_quantile_state(280, 2048)),
  (1, CURDATE(),                          'web',      9, hll_hash('web_u1'), 2250,  9, 2,  9,  450.00, to_quantile_state(250, 2048)),
  (1, DATE_SUB(CURDATE(), INTERVAL 1 DAY),'ios',     16, hll_hash('ios_u2'), 4800, 16, 2, 16, 1580.00, to_quantile_state(300, 2048)),
  (1, DATE_SUB(CURDATE(), INTERVAL 1 DAY),'android', 12, hll_hash('and_u2'), 3240, 12, 3, 12,  199.00, to_quantile_state(270, 2048));

-- ============================================================
-- 11. 路径特征表 path_features
-- ============================================================
DELETE FROM path_features WHERE tenant_id = 1 AND path_id IN ('pf_1001', 'pf_1002', 'pf_1003', 'pf_1004');

INSERT INTO path_features
  (path_id, tenant_id, event_date, user_id, session_id, path_hash, first_event, last_event, path_length, first_3_events, last_3_events, is_converted, conversion_event, conversion_time, start_time, end_time, total_duration_ms, step_count)
VALUES
  ('pf_1001', 1, CURDATE(), 1001, 'sess_1001', 'hash_p1', 'app_launch', 'pay_success',  6, ['app_launch','view_home','view_product'], ['add_to_cart','submit_order','pay_success'], 1, 'pay_success', NOW(), DATE_SUB(NOW(), INTERVAL 5 MINUTE), NOW(), 300000, 6),
  ('pf_1002', 1, CURDATE(), 1002, 'sess_1002', 'hash_p2', 'app_launch', 'add_to_cart',  4, ['app_launch','view_home','view_product'], ['view_home','view_product','add_to_cart'],    0, NULL,          NULL,  DATE_SUB(NOW(), INTERVAL 3 MINUTE), NOW(), 180000, 4),
  ('pf_1003', 1, DATE_SUB(CURDATE(), INTERVAL 1 DAY), 1003, 'sess_1003', 'hash_p1', 'app_launch', 'pay_success', 6, ['app_launch','view_home','view_product'], ['add_to_cart','submit_order','pay_success'], 1, 'pay_success', DATE_SUB(NOW(), INTERVAL 1 DAY), DATE_SUB(DATE_SUB(NOW(), INTERVAL 1 DAY), INTERVAL 6 MINUTE), DATE_SUB(NOW(), INTERVAL 1 DAY), 360000, 6),
  ('pf_1004', 1, DATE_SUB(CURDATE(), INTERVAL 1 DAY), 1005, 'sess_1005', 'hash_p3', 'app_launch', 'view_product',3, ['app_launch','view_home','view_product'], ['app_launch','view_home','view_product'],    0, NULL,          NULL,  DATE_SUB(DATE_SUB(NOW(), INTERVAL 1 DAY), INTERVAL 2 MINUTE), DATE_SUB(NOW(), INTERVAL 1 DAY), 120000, 3);

-- Click heatmap demo events (with page_url, click_x, click_y, element_xpath)
INSERT INTO events_fact (
  event_id, tenant_id, event_time, user_id, device_id, account_id,
  event_category, event_name, event_action, session_id, session_seq,
  platform, os, app_version, channel, country, network, referer,
  click_x, click_y, element_xpath, page_url, viewport_width
) VALUES
  ('evt_click_hm_001', 1, CONCAT(CURDATE(), ' 09:10:01'), 1001, 'dev_1001', 'acc_1001', 'interaction', 'click', 'tap', 'sess_hm_1', 1, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/home', 320, 180, '//*[@id="hero-cta-btn"]', 'https://demo.gowind.cloud/home', 1440),
  ('evt_click_hm_002', 1, CONCAT(CURDATE(), ' 09:10:08'), 1002, 'dev_1002', 'acc_1002', 'interaction', 'click', 'tap', 'sess_hm_2', 1, 'web', 'macOS 15', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/home', 325, 185, '//*[@id="hero-cta-btn"]', 'https://demo.gowind.cloud/home', 1440),
  ('evt_click_hm_003', 1, CONCAT(CURDATE(), ' 09:10:15'), 1003, 'dev_1003', 'acc_1003', 'interaction', 'click', 'tap', 'sess_hm_3', 1, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/home', 330, 178, '//*[@id="hero-cta-btn"]', 'https://demo.gowind.cloud/home', 1440),
  ('evt_click_hm_004', 1, CONCAT(CURDATE(), ' 09:10:22'), 1004, 'dev_1004', 'acc_1004', 'interaction', 'click', 'tap', 'sess_hm_4', 1, 'web', 'macOS 15', '2.1.0', 'googleplay', 'US', 'wifi', 'https://demo.gowind.cloud/home', 322, 182, '//*[@id="hero-cta-btn"]', 'https://demo.gowind.cloud/home', 1440),
  ('evt_click_hm_005', 1, CONCAT(CURDATE(), ' 09:11:02'), 1005, 'dev_1005', 'acc_1005', 'interaction', 'click', 'tap', 'sess_hm_5', 1, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/home', 680, 420, '//*[@id="pricing-nav"]', 'https://demo.gowind.cloud/home', 1440),
  ('evt_click_hm_006', 1, CONCAT(CURDATE(), ' 09:11:19'), 1008, 'dev_1008', 'acc_1008', 'interaction', 'click', 'tap', 'sess_hm_6', 1, 'web', 'macOS 15', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/home', 690, 428, '//*[@id="pricing-nav"]', 'https://demo.gowind.cloud/home', 1440),
  ('evt_click_hm_007', 1, CONCAT(CURDATE(), ' 09:12:04'), 1011, 'dev_1011', 'acc_1011', 'interaction', 'click', 'tap', 'sess_hm_7', 1, 'web', 'Windows 11', '2.1.0', 'tiktok', 'CN', '4g', 'https://demo.gowind.cloud/home', 685, 422, '//*[@id="pricing-nav"]', 'https://demo.gowind.cloud/home', 1440),
  ('evt_click_hm_008', 1, CONCAT(CURDATE(), ' 09:13:11'), 1015, 'dev_1015', 'acc_1015', 'interaction', 'click', 'tap', 'sess_hm_8', 1, 'web', 'macOS 15', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/home', 1080, 62, '//*[@id="header-login-btn"]', 'https://demo.gowind.cloud/home', 1440),
  ('evt_click_hm_009', 1, CONCAT(CURDATE(), ' 09:13:30'), 1022, 'dev_1022', 'acc_1022', 'interaction', 'click', 'tap', 'sess_hm_9', 1, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/home', 1088, 66, '//*[@id="header-login-btn"]', 'https://demo.gowind.cloud/home', 1440),
  ('evt_click_hm_010', 1, CONCAT(CURDATE(), ' 09:15:00'), 1001, 'dev_1001', 'acc_1001', 'interaction', 'click', 'tap', 'sess_hm_1', 2, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/home', 540, 360, '//*[@id="feature-card-1"]', 'https://demo.gowind.cloud/home', 1440),
  ('evt_click_hm_011', 1, CONCAT(CURDATE(), ' 09:16:05'), 1002, 'dev_1002', 'acc_1002', 'interaction', 'click', 'tap', 'sess_hm_10', 1, 'web', 'macOS 15', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/product/101', 960, 520, '//*[@id="add-to-cart-btn"]', 'https://demo.gowind.cloud/product/101', 1440),
  ('evt_click_hm_012', 1, CONCAT(CURDATE(), ' 09:16:20'), 1003, 'dev_1003', 'acc_1003', 'interaction', 'click', 'tap', 'sess_hm_11', 1, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/product/101', 965, 525, '//*[@id="add-to-cart-btn"]', 'https://demo.gowind.cloud/product/101', 1440),
  ('evt_click_hm_013', 1, CONCAT(CURDATE(), ' 09:16:45'), 1005, 'dev_1005', 'acc_1005', 'interaction', 'click', 'tap', 'sess_hm_12', 1, 'web', 'macOS 15', '2.1.0', 'wechat', 'CN', '5g', 'https://demo.gowind.cloud/product/101', 958, 518, '//*[@id="add-to-cart-btn"]', 'https://demo.gowind.cloud/product/101', 1440),
  ('evt_click_hm_014', 1, CONCAT(CURDATE(), ' 09:17:10'), 1008, 'dev_1008', 'acc_1008', 'interaction', 'click', 'tap', 'sess_hm_13', 1, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/product/101', 420, 310, '//*[@id="gallery-thumb-2"]', 'https://demo.gowind.cloud/product/101', 1440),
  ('evt_click_hm_015', 1, CONCAT(CURDATE(), ' 09:17:50'), 1011, 'dev_1011', 'acc_1011', 'interaction', 'click', 'tap', 'sess_hm_14', 1, 'web', 'macOS 15', '2.1.0', 'web', 'CN', 'wifi', 'https://demo.gowind.cloud/product/101', 425, 318, '//*[@id="gallery-thumb-2"]', 'https://demo.gowind.cloud/product/101', 1440);

-- Churned user demo rows (30_60d / 60_90d / 90_plus) for Churn & Lifecycle charts
INSERT INTO users_dim (
  tenant_id, user_id, register_time, register_channel, first_active_date, last_active_date,
  user_level, vip_level, total_events, total_sessions, total_pay_amount, platform, country
) VALUES
  (1, 2001, DATE_SUB(CURDATE(), INTERVAL 70 DAY), 'appstore', DATE_SUB(CURDATE(), INTERVAL 70 DAY), DATE_SUB(CURDATE(), INTERVAL 40 DAY), 3, 1, 18, 4, 29.00, 'ios', 'CN'),
  (1, 2002, DATE_SUB(CURDATE(), INTERVAL 75 DAY), 'googleplay', DATE_SUB(CURDATE(), INTERVAL 75 DAY), DATE_SUB(CURDATE(), INTERVAL 45 DAY), 2, 0, 12, 3, 0.00, 'android', 'US'),
  (1, 2003, DATE_SUB(CURDATE(), INTERVAL 80 DAY), 'web', DATE_SUB(CURDATE(), INTERVAL 80 DAY), DATE_SUB(CURDATE(), INTERVAL 52 DAY), 4, 2, 31, 7, 99.00, 'web', 'CN'),
  (1, 2004, DATE_SUB(CURDATE(), INTERVAL 95 DAY), 'wechat', DATE_SUB(CURDATE(), INTERVAL 95 DAY), DATE_SUB(CURDATE(), INTERVAL 68 DAY), 2, 0, 9, 2, 0.00, 'mini_program', 'CN'),
  (1, 2005, DATE_SUB(CURDATE(), INTERVAL 100 DAY), 'tiktok', DATE_SUB(CURDATE(), INTERVAL 100 DAY), DATE_SUB(CURDATE(), INTERVAL 75 DAY), 3, 1, 22, 5, 19.00, 'android', 'JP'),
  (1, 2006, DATE_SUB(CURDATE(), INTERVAL 110 DAY), 'appstore', DATE_SUB(CURDATE(), INTERVAL 110 DAY), DATE_SUB(CURDATE(), INTERVAL 82 DAY), 5, 3, 44, 10, 199.00, 'ios', 'CN'),
  (1, 2007, DATE_SUB(CURDATE(), INTERVAL 140 DAY), 'web', DATE_SUB(CURDATE(), INTERVAL 140 DAY), DATE_SUB(CURDATE(), INTERVAL 105 DAY), 1, 0, 5, 1, 0.00, 'web', 'US'),
  (1, 2008, DATE_SUB(CURDATE(), INTERVAL 160 DAY), 'googleplay', DATE_SUB(CURDATE(), INTERVAL 160 DAY), DATE_SUB(CURDATE(), INTERVAL 120 DAY), 2, 0, 8, 2, 0.00, 'android', 'CN'),
  (1, 2009, DATE_SUB(CURDATE(), INTERVAL 190 DAY), 'appstore', DATE_SUB(CURDATE(), INTERVAL 190 DAY), DATE_SUB(CURDATE(), INTERVAL 145 DAY), 3, 1, 15, 4, 49.00, 'ios', 'CN');

-- Multi-day events (for Anomaly Detection, Event Trend & Retention cohorts)
INSERT INTO events_fact (
  event_id, tenant_id, event_time, user_id, device_id, account_id,
  event_category, event_name, event_action, session_id, session_seq,
  platform, os, app_version, channel, country, network, referer
) VALUES
  ('evt_d25_01', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 6 DAY), ' 10:00:00'), 1001, 'dev_1001', 'acc_1001', 'lifecycle', 'app_launch', 'open', 's_d25_1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d25_02', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 6 DAY), ' 10:01:00'), 1002, 'dev_1002', 'acc_1002', 'lifecycle', 'app_launch', 'open', 's_d25_2', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', ''),
  ('evt_d25_03', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 6 DAY), ' 10:05:00'), 1001, 'dev_1001', 'acc_1001', 'view', 'view_home', 'view', 's_d25_1', 2, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d25_04', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 6 DAY), ' 10:06:00'), 1003, 'dev_1003', 'acc_1003', 'view', 'view_home', 'view', 's_d25_3', 1, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', ''),
  ('evt_d26_01', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 5 DAY), ' 11:00:00'), 1001, 'dev_1001', 'acc_1001', 'lifecycle', 'app_launch', 'open', 's_d26_1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d26_02', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 5 DAY), ' 11:01:00'), 1002, 'dev_1002', 'acc_1002', 'lifecycle', 'app_launch', 'open', 's_d26_2', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', ''),
  ('evt_d26_03', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 5 DAY), ' 11:02:00'), 1004, 'dev_1004', 'acc_1004', 'lifecycle', 'app_launch', 'open', 's_d26_3', 1, 'web', 'macOS 15', '2.1.0', 'web', 'US', 'wifi', ''),
  ('evt_d26_04', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 5 DAY), ' 11:05:00'), 1001, 'dev_1001', 'acc_1001', 'view', 'view_home', 'view', 's_d26_1', 2, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d27_01', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 4 DAY), ' 12:00:00'), 1001, 'dev_1001', 'acc_1001', 'lifecycle', 'app_launch', 'open', 's_d27_1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d27_02', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 4 DAY), ' 12:01:00'), 1003, 'dev_1003', 'acc_1003', 'lifecycle', 'app_launch', 'open', 's_d27_2', 1, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', ''),
  ('evt_d27_03', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 4 DAY), ' 12:02:00'), 1005, 'dev_1005', 'acc_1005', 'view', 'view_home', 'view', 's_d27_3', 1, 'mini_program', 'iOS 18', '2.1.0', 'wechat', 'CN', '5g', ''),
  ('evt_d28_01', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 3 DAY), ' 09:00:00'), 1001, 'dev_1001', 'acc_1001', 'lifecycle', 'app_launch', 'open', 's_d28_1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d28_02', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 3 DAY), ' 09:02:00'), 1002, 'dev_1002', 'acc_1002', 'lifecycle', 'app_launch', 'open', 's_d28_2', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', ''),
  ('evt_d28_03', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 3 DAY), ' 09:03:00'), 1004, 'dev_1004', 'acc_1004', 'lifecycle', 'app_launch', 'open', 's_d28_3', 1, 'web', 'macOS 15', '2.1.0', 'web', 'US', 'wifi', ''),
  ('evt_d28_04', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 3 DAY), ' 09:04:00'), 1008, 'dev_1008', 'acc_1008', 'lifecycle', 'app_launch', 'open', 's_d28_4', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d28_05', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 3 DAY), ' 09:05:00'), 1001, 'dev_1001', 'acc_1001', 'view', 'view_home', 'view', 's_d28_1', 2, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d28_06', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 3 DAY), ' 09:06:00'), 1002, 'dev_1002', 'acc_1002', 'view', 'view_home', 'view', 's_d28_2', 2, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', ''),
  ('evt_d29_01', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 14:00:00'), 1001, 'dev_1001', 'acc_1001', 'lifecycle', 'app_launch', 'open', 's_d29_1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d29_02', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 14:01:00'), 1005, 'dev_1005', 'acc_1005', 'lifecycle', 'app_launch', 'open', 's_d29_2', 1, 'mini_program', 'iOS 18', '2.1.0', 'wechat', 'CN', '5g', ''),
  ('evt_d29_03', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 14:05:00'), 1001, 'dev_1001', 'acc_1001', 'view', 'view_home', 'view', 's_d29_1', 2, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d29_04', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 14:08:00'), 1003, 'dev_1003', 'acc_1003', 'view', 'view_home', 'view', 's_d29_3', 1, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', ''),
  ('evt_d29_05', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 14:10:00'), 1008, 'dev_1008', 'acc_1008', 'interaction', 'click', 'tap', 's_d29_4', 1, 'web', 'macOS 15', '2.1.0', 'web', 'CN', 'wifi', ''),
  ('evt_d30_01', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 15:00:00'), 1001, 'dev_1001', 'acc_1001', 'lifecycle', 'app_launch', 'open', 's_d30_1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d30_02', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 15:01:00'), 1002, 'dev_1002', 'acc_1002', 'lifecycle', 'app_launch', 'open', 's_d30_2', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', ''),
  ('evt_d30_03', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 15:02:00'), 1003, 'dev_1003', 'acc_1003', 'lifecycle', 'app_launch', 'open', 's_d30_3', 1, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', ''),
  ('evt_d30_04', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 15:05:00'), 1001, 'dev_1001', 'acc_1001', 'view', 'view_home', 'view', 's_d30_1', 2, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', ''),
  ('evt_d30_05', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 15:06:00'), 1002, 'dev_1002', 'acc_1002', 'view', 'view_home', 'view', 's_d30_2', 2, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', ''),
  ('evt_d30_06', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 15:07:00'), 1003, 'dev_1003', 'acc_1003', 'interaction', 'click', 'tap', 's_d30_3', 2, 'web', 'Windows 11', '2.1.0', 'web', 'CN', 'wifi', ''),
  ('evt_d30_07', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 15:08:00'), 1004, 'dev_1004', 'acc_1004', 'interaction', 'click', 'tap', 's_d30_4', 1, 'web', 'macOS 15', '2.1.0', 'web', 'US', 'wifi', '');

-- Game level analysis demo events (lvl_101 / lvl_102 / lvl_103)
INSERT INTO events_fact (
  event_id, tenant_id, event_time, user_id, device_id, account_id,
  event_category, event_name, event_action, object_type, object_id, object_name,
  session_id, session_seq, platform, os, app_version, channel, country, network,
  metrics, context
) VALUES
  ('evt_lvl_101_s1', 1, CONCAT(CURDATE(), ' 10:00:01'), 1001, 'dev_1001', 'acc_1001', 'game', 'level_start', 'start', 'level', 'lvl_101', '1-1 新手森林', 'sess_g1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', {}, {}),
  ('evt_lvl_101_f1', 1, CONCAT(CURDATE(), ' 10:02:10'), 1001, 'dev_1001', 'acc_1001', 'game', 'level_finish', 'finish', 'level', 'lvl_101', '1-1 新手森林', 'sess_g1', 2, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', {'score': 980}, {'stars': '3'}),
  ('evt_lvl_101_s2', 1, CONCAT(CURDATE(), ' 10:05:01'), 1002, 'dev_1002', 'acc_1002', 'game', 'level_start', 'start', 'level', 'lvl_101', '1-1 新手森林', 'sess_g2', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', {}, {}),
  ('evt_lvl_101_f2', 1, CONCAT(CURDATE(), ' 10:07:20'), 1002, 'dev_1002', 'acc_1002', 'game', 'level_finish', 'finish', 'level', 'lvl_101', '1-1 新手森林', 'sess_g2', 2, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', {'score': 860}, {'stars': '2'}),
  ('evt_lvl_101_s3', 1, CONCAT(CURDATE(), ' 10:10:01'), 1003, 'dev_1003', 'acc_1003', 'game', 'level_start', 'start', 'level', 'lvl_101', '1-1 新手森林', 'sess_g3', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', {}, {}),
  ('evt_lvl_101_f3', 1, CONCAT(CURDATE(), ' 10:12:30'), 1003, 'dev_1003', 'acc_1003', 'game', 'level_finish', 'finish', 'level', 'lvl_101', '1-1 新手森林', 'sess_g3', 2, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', {'score': 990}, {'stars': '3'}),
  ('evt_lvl_102_s1', 1, CONCAT(CURDATE(), ' 10:20:01'), 1001, 'dev_1001', 'acc_1001', 'game', 'level_start', 'start', 'level', 'lvl_102', '1-2 迷雾矿洞', 'sess_g1', 3, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', {}, {}),
  ('evt_lvl_102_f1', 1, CONCAT(CURDATE(), ' 10:23:00'), 1001, 'dev_1001', 'acc_1001', 'game', 'level_finish', 'finish', 'level', 'lvl_102', '1-2 迷雾矿洞', 'sess_g1', 4, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', {'score': 750}, {'stars': '2'}),
  ('evt_lvl_102_s2', 1, CONCAT(CURDATE(), ' 10:25:01'), 1002, 'dev_1002', 'acc_1002', 'game', 'level_start', 'start', 'level', 'lvl_102', '1-2 迷雾矿洞', 'sess_g2', 3, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', {}, {}),
  ('evt_lvl_102_x2', 1, CONCAT(CURDATE(), ' 10:27:00'), 1002, 'dev_1002', 'acc_1002', 'game', 'level_fail', 'fail', 'level', 'lvl_102', '1-2 迷雾矿洞', 'sess_g2', 4, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', {}, {}),
  ('evt_lvl_103_s1', 1, CONCAT(CURDATE(), ' 10:30:01'), 1001, 'dev_1001', 'acc_1001', 'game', 'level_start', 'start', 'level', 'lvl_103', '1-3 暗影堡垒', 'sess_g1', 5, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', {}, {}),
  ('evt_lvl_103_x1', 1, CONCAT(CURDATE(), ' 10:33:00'), 1001, 'dev_1001', 'acc_1001', 'game', 'level_fail', 'fail', 'level', 'lvl_103', '1-3 暗影堡垒', 'sess_g1', 6, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', {}, {}),
  ('evt_lvl_103_s2', 1, CONCAT(CURDATE(), ' 10:35:01'), 1003, 'dev_1003', 'acc_1003', 'game', 'level_start', 'start', 'level', 'lvl_103', '1-3 暗影堡垒', 'sess_g3', 3, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', {}, {}),
  ('evt_lvl_103_x2', 1, CONCAT(CURDATE(), ' 10:38:00'), 1003, 'dev_1003', 'acc_1003', 'game', 'level_fail', 'fail', 'level', 'lvl_103', '1-3 暗影堡垒', 'sess_g3', 4, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', {}, {}),
  ('evt_lvl_103_s3', 1, CONCAT(CURDATE(), ' 10:40:01'), 1004, 'dev_1004', 'acc_1004', 'game', 'level_start', 'start', 'level', 'lvl_103', '1-3 暗影堡垒', 'sess_g4', 1, 'web', 'macOS 15', '2.1.0', 'web', 'US', 'wifi', {}, {}),
  ('evt_lvl_103_f3', 1, CONCAT(CURDATE(), ' 10:44:00'), 1004, 'dev_1004', 'acc_1004', 'game', 'level_finish', 'finish', 'level', 'lvl_103', '1-3 暗影堡垒', 'sess_g4', 2, 'web', 'macOS 15', '2.1.0', 'web', 'US', 'wifi', {'score': 820}, {'stars': '3'});

-- Multi-server retention demo events (s1 / s2 / s3 across D0..D6)
INSERT INTO events_fact (
  event_id, tenant_id, event_time, user_id, device_id, account_id,
  event_category, event_name, event_action, session_id, session_seq,
  platform, os, app_version, channel, country, network, server_id
) VALUES
  ('evt_srv_s1_u1_d0', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 6 DAY), ' 10:00:00'), 3001, 'dev_3001', 'acc_3001', 'game', 'app_launch', 'open', 'ss_1_0', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's1'),
  ('evt_srv_s1_u1_d1', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 5 DAY), ' 10:00:00'), 3001, 'dev_3001', 'acc_3001', 'game', 'app_launch', 'open', 'ss_1_1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's1'),
  ('evt_srv_s1_u1_d3', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 3 DAY), ' 10:00:00'), 3001, 'dev_3001', 'acc_3001', 'game', 'app_launch', 'open', 'ss_1_3', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's1'),
  ('evt_srv_s1_u1_d6', 1, CONCAT(CURDATE(), ' 10:00:00'), 3001, 'dev_3001', 'acc_3001', 'game', 'app_launch', 'open', 'ss_1_6', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's1'),
  ('evt_srv_s1_u2_d0', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 6 DAY), ' 11:00:00'), 3002, 'dev_3002', 'acc_3002', 'game', 'app_launch', 'open', 'ss_2_0', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', 's1'),
  ('evt_srv_s1_u2_d1', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 5 DAY), ' 11:00:00'), 3002, 'dev_3002', 'acc_3002', 'game', 'app_launch', 'open', 'ss_2_1', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', 's1'),
  ('evt_srv_s1_u2_d2', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 4 DAY), ' 11:00:00'), 3002, 'dev_3002', 'acc_3002', 'game', 'app_launch', 'open', 'ss_2_2', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', 's1'),
  ('evt_srv_s1_u3_d0', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 6 DAY), ' 12:00:00'), 3003, 'dev_3003', 'acc_3003', 'game', 'app_launch', 'open', 'ss_3_0', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's1'),
  ('evt_srv_s1_u3_d1', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 5 DAY), ' 12:00:00'), 3003, 'dev_3003', 'acc_3003', 'game', 'app_launch', 'open', 'ss_3_1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's1'),
  ('evt_srv_s1_u4_d0', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 6 DAY), ' 13:00:00'), 3004, 'dev_3004', 'acc_3004', 'game', 'app_launch', 'open', 'ss_4_0', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'US', 'wifi', 's1'),
  ('evt_srv_s2_u1_d0', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 5 DAY), ' 10:00:00'), 3011, 'dev_3011', 'acc_3011', 'game', 'app_launch', 'open', 'ss_11_0', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's2'),
  ('evt_srv_s2_u1_d1', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 4 DAY), ' 10:00:00'), 3011, 'dev_3011', 'acc_3011', 'game', 'app_launch', 'open', 'ss_11_1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's2'),
  ('evt_srv_s2_u1_d3', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 10:00:00'), 3011, 'dev_3011', 'acc_3011', 'game', 'app_launch', 'open', 'ss_11_3', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's2'),
  ('evt_srv_s2_u1_d5', 1, CONCAT(CURDATE(), ' 10:00:00'), 3011, 'dev_3011', 'acc_3011', 'game', 'app_launch', 'open', 'ss_11_5', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's2'),
  ('evt_srv_s2_u2_d0', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 5 DAY), ' 11:00:00'), 3012, 'dev_3012', 'acc_3012', 'game', 'app_launch', 'open', 'ss_12_0', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', 's2'),
  ('evt_srv_s2_u2_d1', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 4 DAY), ' 11:00:00'), 3012, 'dev_3012', 'acc_3012', 'game', 'app_launch', 'open', 'ss_12_1', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', 's2'),
  ('evt_srv_s2_u3_d0', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 5 DAY), ' 12:00:00'), 3013, 'dev_3013', 'acc_3013', 'game', 'app_launch', 'open', 'ss_13_0', 1, 'web', 'macOS 15', '2.1.0', 'web', 'CN', 'wifi', 's2'),
  ('evt_srv_s3_u1_d0', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 4 DAY), ' 10:00:00'), 3021, 'dev_3021', 'acc_3021', 'game', 'app_launch', 'open', 'ss_21_0', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's3'),
  ('evt_srv_s3_u1_d1', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 3 DAY), ' 10:00:00'), 3021, 'dev_3021', 'acc_3021', 'game', 'app_launch', 'open', 'ss_21_1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's3'),
  ('evt_srv_s3_u1_d2', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 10:00:00'), 3021, 'dev_3021', 'acc_3021', 'game', 'app_launch', 'open', 'ss_21_2', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's3'),
  ('evt_srv_s3_u1_d4', 1, CONCAT(CURDATE(), ' 10:00:00'), 3021, 'dev_3021', 'acc_3021', 'game', 'app_launch', 'open', 'ss_21_4', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 's3'),
  ('evt_srv_s3_u2_d0', 1, CONCAT(DATE_SUB(CURDATE(), INTERVAL 4 DAY), ' 11:00:00'), 3022, 'dev_3022', 'acc_3022', 'game', 'app_launch', 'open', 'ss_22_0', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', 's3');

-- Game economy demo events (gold / diamond / energy source & sink)
INSERT INTO events_fact (
  event_id, tenant_id, event_time, user_id, device_id, account_id,
  event_category, event_name, event_action, object_type, object_id, object_name,
  session_id, session_seq, platform, os, app_version, channel, country, network, amount
) VALUES
  ('evt_eco_01', 1, CONCAT(CURDATE(), ' 11:00:01'), 1001, 'dev_1001', 'acc_1001', 'economy', 'coin_reward', 'gain', 'item', 'cur_gold', 'gold', 'sess_e1', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 1200.00),
  ('evt_eco_02', 1, CONCAT(CURDATE(), ' 11:02:01'), 1002, 'dev_1002', 'acc_1002', 'economy', 'coin_reward', 'gain', 'item', 'cur_gold', 'gold', 'sess_e2', 1, 'android', 'Android 14', '2.1.0', 'googleplay', 'CN', '5g', 850.00),
  ('evt_eco_03', 1, CONCAT(CURDATE(), ' 11:05:01'), 1001, 'dev_1001', 'acc_1001', 'economy', 'item_buy', 'spend', 'item', 'cur_gold', 'gold', 'sess_e1', 2, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', -1450.00),
  ('evt_eco_04', 1, CONCAT(CURDATE(), ' 11:10:01'), 1003, 'dev_1003', 'acc_1003', 'economy', 'coin_reward', 'gain', 'item', 'cur_diamond', 'diamond', 'sess_e3', 1, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 500.00),
  ('evt_eco_05', 1, CONCAT(CURDATE(), ' 11:12:01'), 1001, 'dev_1001', 'acc_1001', 'economy', 'coin_reward', 'gain', 'item', 'cur_diamond', 'diamond', 'sess_e1', 3, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', 320.00),
  ('evt_eco_06', 1, CONCAT(CURDATE(), ' 11:15:01'), 1003, 'dev_1003', 'acc_1003', 'economy', 'item_buy', 'spend', 'item', 'cur_diamond', 'diamond', 'sess_e3', 2, 'ios', 'iOS 18', '2.1.0', 'appstore', 'CN', 'wifi', -480.00),
  ('evt_eco_07', 1, CONCAT(CURDATE(), ' 11:20:01'), 1004, 'dev_1004', 'acc_1004', 'economy', 'coin_reward', 'gain', 'item', 'cur_energy', 'energy', 'sess_e4', 1, 'web', 'macOS 15', '2.1.0', 'web', 'US', 'wifi', 120.00),
  ('evt_eco_08', 1, CONCAT(CURDATE(), ' 11:22:01'), 1004, 'dev_1004', 'acc_1004', 'economy', 'item_buy', 'spend', 'item', 'cur_energy', 'energy', 'sess_e4', 2, 'web', 'macOS 15', '2.1.0', 'web', 'US', 'wifi', -160.00);
