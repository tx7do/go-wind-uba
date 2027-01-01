<div align="center">

<img src="docs/brand/vortex-tile.svg" width="120" alt="GoWind UBA · 风行用户行为分析平台" />

# GoWind UBA · 风行用户行为分析平台

**开源用户行为分析平台：25+ 分析模型、可切换 ClickHouse / Apache Doris OLAP 引擎、内置 AI 助手——部署在你自己的基础设施上**

[![License](https://img.shields.io/badge/License-MIT-blue.svg?style=flat-square)](./LICENSE)
[![Go Version](https://img.shields.io/badge/Go-1.26+-00ADD8?style=flat-square&logo=Go)](https://go.dev/)
[![Vue](https://img.shields.io/badge/Vue-3.5-4FC08D?style=flat-square&logo=Vue.js)](https://vuejs.org/)
[![Kratos](https://img.shields.io/badge/Kratos-v2-00ADD8?style=flat-square)](https://go-kratos.dev/)
[![Last Commit](https://img.shields.io/github/last-commit/tx7do/go-wind-uba?style=flat-square)](https://github.com/tx7do/go-wind-uba/commits/main)
[![PRs Welcome](https://img.shields.io/badge/PRs-Welcome-brightgreen?style=flat-square)](https://makeapullrequest.com)
[![codecov](https://img.shields.io/codecov/c/github/tx7do/go-wind-uba?style=flat-square&logo=codecov)](https://codecov.io/gh/tx7do/go-wind-uba)

[English](./README.md) | **中文** | [日本語](./README_ja.md)

</div>

---

## 项目亮点

- **25+ 全场景分析模型**：覆盖通用用户行为分析（事件/漏斗/留存/归因/分布/路径/分群/点击/属性/行为序列）、用户深度洞察（生命周期/流失回流/间隔时间/矩阵象限/付费营收/会话分析/异常检测/新老对比/转化路径）、游戏专项（关卡分析/付费分层/LTV/滚服留存/PCU 在线/经济系统）三大类，从基础指标到深度归因再到游戏数值分析一站式覆盖
- **OLAP 数仓二选一**：原生支持 ClickHouse 与 Apache Doris 两种 OLAP 引擎，部署时任选其一（不叠加使用），极致查询性能
- **全链路事件采集**：自研 Web SDK，全埋点（自动 PV/SPA 路由/页面停留）+ 自定义事件，离线补发与采样合规，服务端 UA/IP 补全，数据经 Kafka 实时写入数仓
- **分析→存档→触达增长闭环**：持久化用户分群、自定义看板、指标阈值告警、定时报告订阅、功能开关/A-B 实验、营销触达、自助 SQL 查询、用户 360，从洞察到行动一站式完成
- **AI 助手**：内置 AI 对话（流式输出 + RAG 知识库引用）、平台运维知识一键同步、智能问数（自然语言 → 只读 SQL，租户隔离 + 多重护栏 + 数据访问审计）、模型提供商管理与租户月度 token 配额治理
- **通知与可视化**：多渠道通知域（站内信/邮件/SMS/Webhook）+ 事件路由规则 + 消息模板 + 投递台账；可视化埋点零代码定义事件；rrweb 会话回放还原用户操作
- **多租户架构**：租户数据物理隔离，自动初始化部门、角色与管理员，开箱即用
- **微服务架构**：基于 go-kratos 微服务框架，支持服务发现、链路追踪、分布式缓存
- **风险事件检测**：内置风险规则引擎，支持 Webhook 实时告警，守护业务安全
- **生产就绪**：JWT 鉴权、Casbin/OPA 权限引擎、SSE 消息推送、异步任务调度、Swagger 文档、Docker 一键部署

---

## 界面预览

**分析仪表盘**——实时 KPI、访问趋势、平台与渠道分布：

![分析仪表盘](docs/images/dashboard-analytics.png)

**事件分析**——25 种分析模型之一，指标 / 维度拆分 / 过滤条件自由组合：

![事件分析](docs/images/event-analysis.png)

## 什么是 UBA？

**UBA**（User Behavior Analysis，用户行为分析）是一种数据分析技术，用于收集、分析和报告用户在网站、App 等数字产品上的行为。它可以帮助企业了解用户的偏好、习惯和行为模式，从而优化产品体验、提升转化率、实现精准营销。

> UBA 最早应用于电商领域，通过分析用户的点击、收藏、购买等行为，实现用户画像和精准营销推荐。随后被引入信息安全领域，通过多维度、长周期的关联分析和行为建模，发现潜在的安全威胁。

2015 年，UBA 演化为 **UEBA**（User and Entity Behavior Analytics，用户和实体行为分析），将分析范围从用户扩展到设备、应用程序、端点等所有实体，通过机器学习和统计模型自动建立行为基线，精准识别异常行为。

---

## 分析模型

平台提供 25 个分析模型，分为通用行为分析、用户深度洞察、游戏专项三大类。

### 通用行为分析（10 个）

| 模型         | 典型问题                               |
|------------|------------------------------------|
| **事件分析**   | 最近几个月来，哪个渠道的用户注册量最高？变化趋势如何？        |
| **漏斗分析**   | 从浏览产品，到点击支付的转化与流失情况如何？             |
| **留存分析**   | 新用户在注册后的第 1 天、第 7 天、第 30 天的留存率是多少？ |
| **归因分析**   | 是哪些运营位吸引了用户，让他们购买了这个产品？            |
| **分布分析**   | 揭示单个用户对产品的依赖程度，复购率如何？              |
| **用户路径分析** | 用户如何浏览你的产品？理想路径与实际路径偏差在哪？          |
| **用户分群**   | 过去 30 天购买产品的用户都有谁？如何制定定向营销策略？      |
| **点击分析**   | 用户都点击了哪个界面元素？哪个元素被高频点击？热力图分布如何？  |
| **用户属性分析** | 不同时间的注册用户数的变化趋势如何？用户按省份分布情况如何？     |
| **行为序列分析** | 用户未支付即流失。查看用户的历史行为记录，快速验证流失原因      |

### 用户深度洞察（9 个）

| 模型           | 典型问题                                       |
|--------------|------------------------------------------|
| **用户生命周期**   | DAU 没变，但新用户真的在留存吗？看清大盘的用户结构健康度           |
| **流失与回流**   | 用户在哪个节点彻底流失？哪些行为能触发流失用户重新回来？           |
| **间隔时间分析**  | 用户从注册到第一次付费花了多久？两次购买之间隔了几天？           |
| **矩阵/象限分析** | 哪些是核心功能、哪些是边缘功能？快速识别该优化或下线的功能         |
| **付费/营收分析** | ARPU/ARPPU/付费率/GMV 趋势如何？各渠道 ROI 对比          |
| **会话分析**    | 平均会话时长、跳出率、P50/P90 时长分位、会话深度如何？         |
| **异常检测**    | 昨日哪些事件 PV 暴涨或暴跌？是否疑似埋点丢失/故障？             |
| **新老用户对比**  | 新用户付费率 vs 老用户付费率？行为差异在哪？                |
| **转化路径**    | 群体用户最常见的转化路径是什么？哪条路径转化率最高？            |

### 游戏专项（6 个）

| 模型           | 典型问题                                       |
|--------------|------------------------------------------|
| **关卡分析**    | 哪一关的卡关率最高？玩家被劝退还是内容消耗过快？数值平衡如何？      |
| **付费分层**    | 2% 的大课长贡献了多少收入？二八定律是否成立？                |
| **LTV 生命周期价值** | 用户在第 7/30/90 天的累计付费价值？哪个广告渠道的玩家 LTV 最高？  |
| **滚服留存**    | 各区服的 D1/D3/D7 留存如何？新老服生态差异在哪？            |
| **PCU/ACU 在线** | 同时在线峰值（PCU）和平均在线（ACU）是多少？              |
| **经济系统**    | 金币/钻石的产出与消耗是否平衡？有没有通涨倾向或刷币迹象？          |

---

## 技术栈

### 后端

| 层级      | 技术                        | 说明                  |
|---------|---------------------------|---------------------|
| 语言      | Go 1.25+                  | 高性能编译型语言            |
| 框架      | go-kratos v2              | B站开源微服务框架           |
| 依赖注入    | 手写装配（wiring.go）     | 无 DI 框架，`make register` 辅助登记 |
| ORM     | Ent                       | Go 实体框架（PostgreSQL） |
| OLAP 引擎 | ClickHouse / Apache Doris | 列式存储，极致分析性能         |
| 消息队列    | Kafka                     | 高吞吐事件流处理            |
| 缓存      | Redis                     | 内存数据库               |
| 对象存储    | SeaweedFS                 | S3 兼容对象存储（MinIO 社区版停维护后的替代，容器服务名沿用 minio） |
| 服务注册    | Etcd / Consul             | 服务发现与配置             |
| 链路追踪    | Jaeger + OpenTelemetry    | 分布式可观测              |
| API 定义  | Protobuf + buf.build      | 接口契约优先              |
| 权限引擎    | Casbin / OPA              | 策略驱动鉴权              |
| 异步任务    | Asynq                     | 基于 Redis 的异步任务队列    |
| BI 平台   | Apache Superset           | 数据可视化与报表            |

### 管理后台前端

| 技术             | 说明         |
|----------------|------------|
| Vue 3          | 渐进式前端框架    |
| TypeScript     | 类型安全       |
| Ant Design Vue | 企业级 UI 组件库 |
| Vben Admin     | 后台管理框架     |
| Vite           | 新一代构建工具    |

### 数据采集 SDK

| SDK                  | 适用平台                 | 说明                            |
|----------------------|----------------------|-------------------------------|
| Web SDK (TypeScript) | 浏览器 / Node           | 网页端事件采集，自动埋点 + 自定义事件，sendBeacon 卸载兜底 |
| C# SDK (.NET)        | Unity（原生 + WebGL）/ Godot 4 / .NET | 游戏/客户端埋点，批量上报 + 重试降级，零依赖核心库 |
| Flutter SDK (Dart)   | Android / iOS / Windows / macOS / Linux | 移动端/桌面端埋点，离线队列补发 + 会话轮换 + 生命周期自动埋点（Flutter Web 暂不支持） |
| 微信 SDK (TypeScript) | 微信小程序 / 小游戏       | 小程序端埋点，App/Page 自动埋点 + 离线补发 + AB 开关 |
| Go SDK               | Go 服务端               | 服务端事件源（支付/订单/风控），零依赖，内存队列补发 |
| Java SDK             | Java 服务端             | 服务端事件源（订单/支付/风控），零依赖（JDK 11+） |
| Android SDK (Kotlin) | Android 原生            | 原生 App 埋点，Activity 自动 page_view + 落盘补发 |
| iOS SDK (Swift)      | iOS / macOS            | 原生 App 埋点，SPM 包，UserDefaults 落盘补发（不采集 IDFA） |
| Python SDK           | Python 服务端           | 脚本/自动化任务事件源，零依赖（仅标准库） |
| Unreal SDK (C++)     | UE 游戏（PC / 主机）      | 核心 C++17 零依赖 + UE 插件壳（FHttpModule 桥接） |
| HarmonyOS SDK (ArkTS) | HarmonyOS（鸿蒙）       | 原生 App 埋点，hvigor library（需 DevEco 验证） |

> 接入指引见 [数据采集 SDK 接入指南](docs/sdk_integration.md)。

---

## 系统架构

```mermaid
graph TB
    SDK["客户端层<br/>Web SDK · App SDK · 小程序 SDK"]
    Collector["Collector Service<br/>埋点数据接收 · 校验 · 转发"]
    Kafka["Kafka<br/>uba_events_raw · uba_risk_events"]
    Core["Core Service<br/>分析建模 · 风险检测 · 标签管理 · 事件读写"]
    Admin["Admin Service<br/>管理后台 BFF · 权限管理 · 报表 · 配置"]
    Frontend["管理后台前端<br/>Vue 3 + Ant Design Vue + Vben Admin"]
    Ingest["uba-ingest<br/>建表 · Routine Load 装配 · 每日 ETL · 健康度"]
    OLAP[(OLAP 引擎<br/>ClickHouse 或 Apache Doris 二选一)]

    SDK -->|"事件上报"| Collector
    Collector -->|"produce"| Kafka
    Kafka -->|"自动拉取入仓"| OLAP
    Ingest -.->|"装配 / 调度 / 观测（仅 Doris）"| OLAP
    Core -->|"分析查询"| OLAP
    Core -->|"gRPC"| Admin
    Admin -->|"HTTP / gRPC"| Frontend
```

> 事件的搬运不经过 Go：`Collector` 只负责写入 Kafka，入仓由 OLAP 引擎自己拉取 —— Doris 用
> **Routine Load**，ClickHouse 用 **Kafka 表引擎 + 物化视图**。`uba-ingest` 负责把 Doris 这条
> 管道装好并盯着它（见下方「打通数据入仓」）。

---

## 核心功能

### 数据采集与管理

| 功能   | 说明                                                 |
|------|----------------------------------------------------|
| 事件采集 | 支持自定义事件上报，Web SDK 零代码接入                            |
| 全埋点采集 | 自动 page_view（SPA 路由监听）、页面停留与点击坐标，无需逐点埋点      |
| 可靠上报 | 队列本地持久化（崩溃/断网自动补发）、会话级采样、隐私合规开关          |
| 服务端补全 | UA 解析（操作系统/浏览器/设备类型）与 IP 地理兜底，客户端不可信字段不依赖 |
| 应用管理 | 管理采集应用，生成 AppID / AppKey，配置采集参数                    |
| 数据同步 | 同一份业务模型可落到 ClickHouse 或 Doris 任一引擎，字段、分区、索引、主键保持一致 |
| 会话管理 | 自动关联用户会话，支持会话级行为分析                                 |

### 分析模型

| 功能       | 说明                       |
|----------|--------------------------|
| 事件分析     | 多维度事件统计与趋势分析             |
| 漏斗分析     | 自定义漏斗步骤，计算转化率与流失率        |
| 留存分析     | 新用户 / 活跃用户留存，支持多时间粒度     |
| 归因分析     | 多触点归因，识别关键转化路径           |
| 分布分析     | 用户行为频次分布，揭示用户依赖度         |
| 路径分析     | 用户行为路径可视化，发现关键路径         |
| 用户分群     | 基于行为特征的用户分群，支持定向营销       |
| 点击分析     | 界面元素点击热力图分析              |
| 属性分析     | 用户属性多维度统计与趋势分析           |
| 行为序列     | 用户历史行为时序展示，快速定位问题        |
| 用户生命周期   | 新/活跃/留存/流失/回流 阶段分布，看清大盘结构 |
| 流失与回流    | 静默天数判定流失，回流触发事件分析        |
| 间隔时间分析   | 两事件之间的时间间隔分布与分位          |
| 矩阵/象限分析  | 双轴分四象限，识别核心/边缘功能         |
| 付费/营收分析  | ARPU/ARPPU/付费率/GMV 趋势   |
| 会话分析     | 跳出率/时长分位/会话深度            |
| 异常检测     | 事件环比涨跌 + 7 日基线异常预警        |
| 新老用户对比   | 新/老用户构成与行为、付费差异          |
| 转化路径     | 群体路径 TOP + 转化率           |
| 关卡分析     | 通过率/卡关率/满星率/数值平衡（游戏）     |
| 付费分层     | 大/中/小课长分层 + 收入贡献（游戏）     |
| LTV       | 历史生命周期价值，支持按渠道分组（游戏）     |
| 滚服留存     | 按区服分组的留存（游戏）             |
| PCU/ACU   | 同时在线峰值与均值（游戏）            |
| 经济系统     | 代币产出/消耗平衡，监控通涨（游戏）       |

### 增长闭环

| 功能        | 说明                                        |
|-----------|-------------------------------------------|
| 持久化用户分群   | 圈选定义保存，定时/手动刷新，成员下钻；漏斗与圈选页一键存为分群 |
| 自定义看板     | 分析模型组件自由组页（趋势/活跃/分布/漏斗/留存），参数快照存档 |
| 指标阈值告警    | 事件量/活跃/金额阈值监控，站内信 + Webhook 双通道，静默期防打扰 |
| 定时报告      | 周期执行分析查询，摘要与 CSV 经站内信/Webhook 定时送达 |
| 功能开关/AB 实验 | 多变量 + 千分比权重 + 放量比例，一致性哈希稳定分流，实验结果自动聚合 |
| 用户 360    | 行为序列 + 用户标签 + 身份识别（ID-Mapping）个体档案页 |
| 自助 SQL 查询 | 只读白名单 + 行数上限 + 超时管控的 OLAP 查询控制台，结果可导出 |
| ID-Mapping 引擎 | 登录用户与设备共现自动构建跨端身份关联                |
| 动态标签      | 规则表达式周期计算人群，自动写入用户标签              |
| 通知管理      | 多渠道通知（站内信/邮件/SMS/Webhook），事件路由规则、消息模板、投递台账，渠道测试与试投 |
| 营销触达      | 分群 × 文案 × 站内信群发，立即/定时发送，发送进度与统计     |
| 可视化埋点     | 页面 + 元素 XPath → 事件名，零代码定义埋点，SDK 自动匹配上报 |
| 会话回放      | 基于 rrweb 录制用户操作，分块上传，管理端播放器还原用户行为 |

### 风险与安全

| 功能         | 说明                    |
|------------|-----------------------|
| 风险规则引擎     | 可视化配置风险检测规则，支持多维度条件组合 |
| 风险事件管理     | 自动检测风险事件，支持人工审核与处理    |
| 风险事件推送     | 订阅 Kafka 风险事件流，高风险事件自动触发网络钩子 |
| Webhook 告警 | 风险与告警事件实时推送第三方系统（HMAC 签名 + 重试 + 投递日志） |

### 组织与权限

| 功能    | 说明                       |
|-------|--------------------------|
| 多租户管理 | 租户数据隔离，自动初始化部门、角色与管理员    |
| 用户管理  | 用户全生命周期管理，支持多角色、多部门绑定    |
| 角色管理  | 精细化配置菜单权限、接口权限与数据权限      |
| 权限管理  | 权限分组、菜单节点与权限点管理，支持按钮级控制  |
| 字典管理  | 数据字典大类与子项管理，联动查询、排序、导入导出 |

### 系统运维

| 功能   | 说明                       |
|------|--------------------------|
| 文件管理 | 文件上传至 OSS 或本地，支持预览、下载、删除 |
| 缓存管理 | 缓存实时查询，按键精准清除或批量清理       |
| 消息通知 | 多级消息分类，向指定用户发送站内消息       |
| 登录日志 | 登录成功/失败日志，含 IP、设备、时间     |
| 操作日志 | 全链路操作日志，支持详情追溯           |
| 任务调度 | 定时任务管理，支持启动/暂停/立即执行      |

---

## 项目结构

```
go-wind-uba/
├── backend/                            # 后端项目
│   ├── api/                            # Protobuf API 定义与生成代码
│   │   ├── protos/                     # .proto 源文件（按领域分层）
│   │   │   ├── admin/                  # 管理后台接口
│   │   │   ├── audit/                  # 审计接口
│   │   │   ├── authentication/         # 认证接口
│   │   │   ├── collector/              # 数据采集接口
│   │   │   ├── dict/                   # 字典接口
│   │   │   ├── identity/               # 身份接口
│   │   │   ├── internal_message/       # 站内消息接口
│   │   │   ├── permission/             # 权限接口
│   │   │   ├── resource/               # 资源接口
│   │   │   ├── storage/                # 文件存储接口
│   │   │   ├── task/                   # 任务接口
│   │   │   └── uba/                    # UBA 核心接口
│   │   └── gen/go/                     # buf 生成的 Go 代码
│   ├── app/                            # 服务应用
│   │   ├── admin/service/              # Admin 服务（管理后台 BFF）
│   │   ├── collector/service/          # Collector 服务（埋点采集 BFF）
│   │   └── core/service/               # Core 服务（核心业务逻辑）
│   ├── cmd/                            # 运维命令行工具
│   │   └── uba-ingest/                 # 入仓装配 CLI（建表 · Routine Load · 每日 ETL · 健康度）
│   ├── pkg/                            # 公共包
│   │   ├── authorizer/                 # 鉴权引擎
│   │   ├── constants/                  # 常量定义
│   │   ├── crypto/                     # 加密工具（AES-GCM）
│   │   ├── dorisinit/                  # Doris 入仓装配的纯逻辑（脚本切分 · 渲染 · 决策）
│   │   ├── jwt/                        # JWT 工具
│   │   ├── metadata/                   # 元数据管理
│   │   ├── middleware/                 # 中间件（鉴权/日志/Ent/元数据）
│   │   ├── oss/                        # 对象存储（S3 兼容：SeaweedFS）
│   │   ├── serviceid/                  # 服务标识
│   │   ├── task/                       # 异步任务
│   │   ├── topic/                      # Kafka Topic 管理
│   │   └── utils/                      # 通用工具
│   ├── sql/                            # 数据库脚本
│   │   ├── clickhouse/                 # ClickHouse 建表脚本
│   │   ├── doris/                      # Doris 建表脚本（Go 模板，由 uba-ingest 渲染执行）
│   │   └── postgresql/                 # PostgreSQL 建表脚本
│   ├── scripts/                        # 部署脚本
│   │   ├── deploy/                     # PM2 部署脚本
│   │   ├── docker/                     # Docker 部署脚本
│   │   └── env/                        # 环境安装脚本
│   └── docs/                           # 文档
├── frontend/                           # 前端项目
│   └── admin/                          # 管理后台（Vue 3 + Vben Admin）
├── sdk/                                # 全部数据采集 SDK（11 端，见 sdk/README.md）
│   ├── web/uba/                        # 浏览器/Node 埋点 TS SDK
│   ├── wechat/uba/                     # 微信小程序/小游戏埋点 TS SDK
│   ├── csharp/                         # C# SDK（Unity / Godot / .NET）
│   ├── flutter/uba/                    # Flutter SDK（Android / iOS / 桌面）
│   ├── go/uba/                         # Go 服务端 SDK
│   ├── java/uba/                       # Java 服务端 SDK
│   ├── android/uba/                    # Android SDK（Kotlin）
│   ├── ios/uba/                        # iOS/macOS SDK（Swift）
│   ├── python/uba/                     # Python 服务端 SDK
│   ├── unreal/uba/                     # Unreal SDK（C++）
│   └── harmonyos/uba/                  # HarmonyOS SDK（ArkTS）
└── LICENSE                             # MIT 开源许可
```

---

## 📚 文档导航

| 文档 | 说明 | 适用读者 |
|------|------|---------|
| [上手教程](docs/tutorial.md) | 从零到看见第一条事件的端到端 walkthrough | 首次接入 / 试用评估 |
| [数据分析教程](docs/analytics-tutorial.md) | 25 个分析模型怎么用：漏斗/留存/下钻/看板 | 分析师 / 运营 / 产品 |
| [增长闭环教程](docs/growth-tutorial.md) | 分群/触达/AB实验/告警/定时报告的任务链 | 运营 / 增长 |
| [AI 助手教程](docs/ai-tutorial.md) | 智能问数/知识库/对话与提供商配额管理 | 所有人 / 管理员 |
| [系统架构](docs/architecture.md) | 服务职责、数据流转、存储分层、关键设计模式 | 想理解整体设计的人 |
| [二次开发导引](docs/development_guide.md) | 代码生成管线、新增服务/实体/分析聚合/前端页面 | 二次开发者 |
| [SDK 接入指南](docs/sdk_integration.md) | 获取 appId/appSecret、SDK 选型、上报协议、字段全集 | 埋点接入方 |
| [Web SDK 文档](sdk/web/uba/README.md) | Web SDK 完整 API | Web 端接入 |
| [C# SDK 文档](sdk/csharp/README.md) | C# SDK（Unity/Godot）完整 API | 游戏/客户端接入 |
| [Flutter SDK 文档](sdk/flutter/uba/README.md) | Flutter SDK 完整 API | 移动端/桌面端接入 |
| [微信 SDK 文档](sdk/wechat/uba/README.md) | 微信小程序/小游戏 SDK 完整 API | 小程序接入 |
| [Go SDK 文档](sdk/go/uba/README.md) | Go 服务端 SDK 完整 API | 服务端事件源 |
| [Java SDK 文档](sdk/java/uba/README.md) | Java 服务端 SDK 完整 API | 服务端事件源 |
| [Android SDK 文档](sdk/android/uba/README.md) | Android SDK 完整 API | Android 原生接入 |
| [iOS SDK 文档](sdk/ios/uba/README.md) | iOS/macOS SDK 完整 API | iOS 原生接入 |
| [Python SDK 文档](sdk/python/uba/README.md) | Python 服务端 SDK 完整 API | 服务端事件源 |
| [Unreal SDK 文档](sdk/unreal/uba/README.md) | Unreal SDK 完整 API | UE 游戏接入 |
| [HarmonyOS SDK 文档](sdk/harmonyos/uba/README.md) | HarmonyOS SDK 完整 API | 鸿蒙原生接入 |
| [部署文档](backend/docs/build_deploy.md) | 构建、Docker 部署 | 运维 |
| [Superset 部署](backend/docs/deploy_superset.md) | BI 可视化平台对接 | 数据分析 |

---

## 快速开始

### 环境要求

| 工具      | 版本         |
|---------|------------|
| Go      | 1.25+      |
| Node.js | >= 20.10.0 |
| pnpm    | >= 9.12.0  |
| Docker  | 20.0+      |
| buf     | 最新版        |

### 环境脚本

- **Linux / macOS 开发环境**：`scripts/env/install_unix_dev.sh`
- **Linux / macOS 生产环境**：`scripts/env/install_unix_prod.sh`
- **Windows 开发环境**：`scripts/env/install_windows_dev.ps1`

### Docker 两种部署模式

- **full_deploy 完整模式**：同步启动中间件 + 后端应用，适用于一键演示、生产部署
- **libs_only 依赖模式（推荐开发）**：仅启动中间件，应用本地 IDE 运行调试

### 1. 启动依赖服务

Linux / macOS：

```bash
cd backend

# 赋予脚本执行权限
chmod +x scripts/**/*.sh

# 仅启动中间件依赖（推荐开发）
./scripts/docker/libs_only.sh

# 一键完整部署（中间件 + 后端服务）
./scripts/docker/full_deploy.sh
```

Windows（PowerShell 管理员）：

```powershell
cd backend

# 放行脚本策略（首次仅需执行一次）
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser

# 仅启动中间件依赖（推荐开发）
.\scripts\docker\libs_only.ps1

# 一键完整部署（中间件 + 后端服务）
.\scripts\docker\full_deploy.ps1
```

### 2. 启动后端服务

```bash
cd backend

# 安装依赖
go mod tidy

# 初始化开发环境（安装 protoc 插件和 CLI 工具）
make init

# 生成代码（ent + api + openapi）
make gen

# 构建所有服务
make build

# 运行 Core 服务
go run ./app/core/service/cmd/server/ -c ./app/core/service/configs

# 运行 Admin 服务
go run ./app/admin/service/cmd/server/ -c ./app/admin/service/configs

# 运行 Collector 服务
go run ./app/collector/service/cmd/server/ -c ./app/collector/service/configs
```

### 3. 初始化数据库

PostgreSQL 的表结构由 ent 在 Core 首次启动时自动迁移（`app/core/service/configs/data.yaml` 里
`data.database.migrate: true`），因此字典种子数据要在上面第 2 步跑过 Core 之后再灌；OLAP 侧按引擎选择：

```bash
cd backend

# PostgreSQL（业务库）：只需导入字典/初始数据（表结构已自动迁移）
psql -h localhost -U postgres -d gwubd -f sql/postgresql/default-data.sql

# 可选：演示数据
psql -h localhost -U postgres -d gwubd -f sql/postgresql/demo-data.sql

# ClickHouse（分析引擎，与 Doris 二选一）：推荐用 uba-ingest ch-apply 自动装配（建库 + 按序执行全部脚本）；
#   手工执行则按文件名顺序跑以下纯 SQL
clickhouse-client --queries-file sql/clickhouse/1_base_tables.sql sql/clickhouse/02_kafka_tables.sql sql/clickhouse/03_aggregate_tables.sql sql/clickhouse/04_indexes.sql sql/clickhouse/05_views.sql

# Doris（分析引擎，与 ClickHouse 二选一）：脚本含 {{...}} 占位符，不能直接执行，见下一步 uba-ingest apply
```

### 4. 打通数据入仓（Doris Routine Load）

SDK 上报的事件先由 Collector 写入 Kafka，**从 Kafka 搬进 Doris 由 Doris 自己的 Routine Load 完成**
—— 不在 Go 侧写消费者是有意的设计：调度、并发、重试与消费位点交给 FE。
装配与观测统一走 `uba-ingest`：

```bash
cd backend

# 构建入仓运维 CLI
make ingest

# 建 go_wind_uba 库表，并确保声明的 Routine Load 任务在跑（幂等；--wait 等 Doris 就绪）
./bin/uba-ingest -c app/core/service/configs apply --wait 5m

# 观测：任务状态 / 位点延迟 / 错误计数；脚本声明了但没在消费 → 退出码 1
./bin/uba-ingest -c app/core/service/configs status --json

# 每日聚合回算（等价 cron；容器部署时由 ingest-etl 常驻代管）
./bin/uba-ingest -c app/core/service/configs etl --loop --at 02:00

# 白天也能查到当天数据：日内刷新（每小时幂等重算"今天"；仅 replace 语义小节，ch-etl 同样支持 --every）
./bin/uba-ingest -c app/core/service/configs etl --loop --every 1h

# 选 ClickHouse 时的等价操作：ch-apply 装配 schema；ch-etl 每日回算 sessions/users 宽表并收敛去重
./bin/uba-ingest -c app/core/service/configs ch-apply --wait 5m
./bin/uba-ingest -c app/core/service/configs ch-etl --loop --at 02:00
```

DSN 与 broker 只从 `configs` 或环境变量（`UBA_DORIS_DSN` / `UBA_KAFKA_BROKERS`）读取，不走命令行。
上面的装配与每日回算在 Docker Compose 部署下已接好：`ingest`（一次性 `apply`）、`ingest-etl`（常驻调度，
healthcheck 就是 `status`）与 `ingest-etl-intraday`（日内新鲜度，每小时重算当天）。
细节与改动守则见 `backend/AGENTS.md` 第 6 节。

### 5. 启动前端

```bash
cd frontend/admin

# 安装依赖
pnpm install

# 启动开发服务器
pnpm dev
```

### 常用命令

```bash
cd backend

# 生成 Protobuf API 代码
make api

# 生成 OpenAPI 文档
make openapi

# 生成 TypeScript 代码
make ts

# 一键生成全部代码（ent + api + openapi）
make gen

# 构建所有服务
make build

# 构建入仓运维 CLI
make ingest

# 运行测试
make test

# 代码检查
make lint

# Docker Compose 启动依赖
make docker-libs

# Docker Compose 完整部署
make docker-up
```

---

## 后端服务说明

| 服务                    | 说明                                     | 端口                      |
|-----------------------|----------------------------------------|-------------------------|
| **Core Service**      | 核心业务服务，负责事件存储、分析建模、风险检测、标签管理、数据同步等核心逻辑 | gRPC: 动态端口（经 etcd 服务发现） |
| **Admin Service**     | 管理后台 BFF，提供用户管理、权限管理、配置管理、报表查询等接口      | HTTP: 5600 / SSE: 5601 |
| **Collector Service** | 埋点采集 BFF，接收客户端事件上报数据，校验并转发至消息队列        | HTTP: 5700 |

---

## OLAP 引擎选型与 Schema 设计

- **ClickHouse 与 Apache Doris 为二选一关系**，但开关 `data.UseClickHouse` 目前是 `internal/data/data.go` 里的**编译期常量 `false`**：ClickHouse 分支被编译掉，实际只有 Doris 在跑。换引擎需改该常量并重新构建。ClickHouse 侧的读数逻辑已与 Doris 对齐（事件去重 / FINAL 读 / 派生表按天回算），切换前先 `uba-ingest ch-apply` 装配、再以 `ch-etl --loop` 按天回算；存量部署迁移与残余口径差异见 `docs/architecture.md` 的「OLAP 引擎二选一」一节
- 两种引擎共用同一份业务模型，字段、分区、索引、主键定义保持一致
- 支持 struct 定义自动生成、注解（json、ch）自动处理
- 支持批量数据写入，严格模式下自动补齐 NOT NULL 字段
- 落库后可进一步优化字段类型、索引、分区等，参考 `backend/sql/` 脚本

---

## SDK 接入

> 完整的接入流程（创建应用获取 appId/appSecret、SDK 选型、上报协议）见
> [数据采集 SDK 接入指南](docs/sdk_integration.md)。

### Web SDK 快速接入

```ts
import { UbaClient } from '@go-wind-uba/uba-sdk';

// 初始化（单例，appId/appSecret 在管理后台「应用管理」中创建应用后获得）
const uba = UbaClient.init({
  appId: 'your_app_id',
  appSecret: 'your_app_secret',
  endpoint: 'http://localhost:5700', // collector 服务地址
});

// 设置公共属性（后续每条事件自动携带）
uba.setSuperProperties({ platform: 'web', version: '1.0.0' });

// 上报自定义事件
uba.track('page_view', { page: '/home', title: '首页' });

// 登录后绑定用户
uba.identify(1001);
uba.track('purchase', { orderId: 'ORD-001' }, { amount: '99.90', quantity: 1 });
```

> 详见 [Web SDK 文档](sdk/web/uba/README.md)

### C# SDK（Unity / Godot）

```csharp
using Uba;

var client = new UbaClient(new UbaConfig {
    AppId = "your_app_id",
    AppSecret = "your_app_secret",
    Endpoint = "http://localhost:5700",
});

client.Track("scene_load", new() { ["scene"] = "Main" });
```

> Unity WebGL 必须使用 `UnityWebRequestTransport`（HttpClient 在 WebGL 不可用）。
> 详见 [C# SDK 文档](sdk/csharp/README.md)

### Flutter SDK 快速接入

```dart
import 'package:flutter/material.dart';
import 'package:uba_flutter/uba_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化（单例，appId/appSecret 在管理后台「应用管理」中创建应用后获得）
  final client = await UbaClient.init(UbaConfig(
    appId: 'your_app_id',
    appSecret: 'your_app_secret',
    endpoint: 'http://localhost:5700', // collector 服务地址
    appVersion: '1.0.0',
  ));

  // 退后台自动 flush + 会话轮换
  UbaLifecycleObserver(client).register();
  runApp(const MyApp());
}

// 设置公共属性（后续每条事件自动携带）
client.setSuperProperties({'version': '1.0.0'});

// 上报自定义事件
client.track('button_click', properties: {'scene': 'home'});

// 登录后绑定用户
client.identify(1001);
```

> 详见 [Flutter SDK 文档](sdk/flutter/uba/README.md)

### 微信小程序/小游戏 SDK 快速接入

```ts
import { UbaClient } from '@go-wind-uba/uba-wechat-sdk';

// 初始化（单例，appId/appSecret 在管理后台「应用管理」中创建应用后获得）
const uba = UbaClient.init({
  appId: 'your_app_id',
  appSecret: 'your_app_secret',
  endpoint: 'https://collector.example.com', // 需加入小程序 request 合法域名
});

App(uba.instrumentApp({ onLaunch() {} })); // onHide 自动 flush + 会话轮换
Page(uba.instrumentPage({ onLoad() {} })); // onLoad 自动埋 page_view

uba.track('button_click', { scene: 'home' });
uba.identify(1001);
```

> 详见 [微信 SDK 文档](sdk/wechat/uba/README.md)

### Go 服务端 SDK 快速接入

```go
import "go-wind-uba/sdk/go/uba"

client, _ := uba.NewClient(uba.Config{
    AppID: "your_app_id", AppSecret: "your_app_secret",
    Endpoint: "http://localhost:5700",
})
defer client.Close()

client.Identify(1001)
client.Track("order_paid", uba.P{"orderId": "ORD-001"},
    &uba.TrackOptions{ObjectType: "order", Amount: "99.90"})
```

> 详见 [Go SDK 文档](sdk/go/uba/README.md)

### Java 服务端 SDK 快速接入

```java
import com.gowind.uba.*;

UbaClient client = new UbaClient(new UbaConfig()
        .appId("your_app_id").appSecret("your_app_secret")
        .endpoint("http://localhost:5700"));
client.identify(1001);
client.track("order_paid", TrackOptions.p("orderId", "ORD-001"),
        new TrackOptions().objectType("order").amount("99.90"));
client.close();
```

> 详见 [Java SDK 文档](sdk/java/uba/README.md)

### Android SDK 快速接入

```kotlin
// Application.onCreate（android/ 适配层源码拷入宿主工程）
UbaAndroid.init(this, UbaConfig(
    appId = "your_app_id", appSecret = "your_app_secret",
    endpoint = "http://localhost:5700", autoTrackLaunch = true,
))

UbaAndroid.client?.track("button_click", mapOf("scene" to "home"))
UbaAndroid.client?.identify(1001)
```

> 详见 [Android SDK 文档](sdk/android/uba/README.md)

### iOS SDK 快速接入

```swift
import UbaSDK

let client = UbaClient(config: UbaConfig(
    appId: "your_app_id", appSecret: "your_app_secret",
    endpoint: "http://localhost:5700", autoTrackLaunch: true
))
client.identify(1001)
client.track("button_click", properties: ["scene": "home"])
```

> 详见 [iOS SDK 文档](sdk/ios/uba/README.md)

### Python SDK 快速接入

```python
from uba import UbaClient, UbaConfig, TrackOptions

client = UbaClient(UbaConfig(
    app_id="your_app_id", app_secret="your_app_secret",
    endpoint="http://localhost:5700",
))
client.identify(1001)
client.track("order_paid", {"orderId": "ORD-001"},
             TrackOptions(object_type="order", amount="99.90"))
client.close()
```

> 详见 [Python SDK 文档](sdk/python/uba/README.md)

### Unreal SDK 快速接入

```cpp
// UnrealPlugin/ 拷入工程 Plugins/，C++ 初始化（Blueprint 有同名节点）
#include "UbaSubsystem.h"
FUbaSettings Settings;
Settings.AppId = TEXT("your_app_id");
Settings.AppSecret = TEXT("your_app_secret");
Settings.Endpoint = TEXT("http://localhost:5700");
GEngine->GetEngineSubsystem<UUbaSubsystem>()->Init(Settings);
```

> 详见 [Unreal SDK 文档](sdk/unreal/uba/README.md)

### HarmonyOS SDK 快速接入

```ts
import { UbaClient, UbaConfig, loadDeviceId } from '@go-wind/uba-harmonyos'

const config = new UbaConfig()
config.appId = 'your_app_id'
config.appSecret = 'your_app_secret'
config.endpoint = 'https://collector.example.com'
const deviceId = await loadDeviceId(this.context)
const client = await UbaClient.create(config, deviceId)
client.track('button_click', new Map([['scene', 'home']]))
```

> 详见 [HarmonyOS SDK 文档](sdk/harmonyos/uba/README.md)

---

## 参考资料

- [铸龙-BI（用户事件分析平台）](https://www.yuque.com/jianghurenchenggolang/oehqme/hen7qy#JFdyf)
- [做产品经理，你必须要掌握的AARRR模型！](https://www.woshipm.com/operate/5460612.html)
- [用户行为分析与BI的区别？请拿好这份指南！](https://www.niutoushe.com/54408)
- [掌握这几个重点，轻松搞定用户行为分析思路！](https://www.fanruan.com/bw/zwoz)
- [什么是商业智能 (BI)？](https://www.sap.cn/products/technology-platform/cloud-analytics/what-is-business-intelligence-bi.html)
- [Business Intelligence in Microservices: Improving Performance](https://dzone.com/articles/business-intelligence-in-microservices-improving-p)
- [ClickHouse 在实时场景的应用和优化](https://mp.weixin.qq.com/s/hqUCFSr8cu3x3u8HCA6WYg)
- [从维护数百张表到一张表 —— UEI 模型](https://zhuanlan.zhihu.com/p/623182999)

---

## 相关项目

- [go-wind-admin](https://github.com/tx7do/go-wind-admin) — 开箱即用的企业级前后端一体中后台脚手架
- [go-wind-cms](https://github.com/tx7do/go-wind-cms) — 开箱即用的企业级前后端一体内容平台

---

## 企业版

开源版之外提供**企业版**(私有部署商业许可),在开源版基础上增加:

| 能力 | 说明 |
|---|---|
| 单点登录(SSO) | OIDC 对接企业 IdP(Keycloak / Entra ID / 钉钉等) |
| 字段级权限 | 用户邮箱/手机号等敏感字段按角色脱敏 |
| 数据留存分级 | 按表配置事件数据留存天数(Doris / ClickHouse) |
| 席位与事件量配额 | license 控制用户席位与日采集事件量 |
| 商业支持 | 安装交付、升级支持与 SLA |

开源版(本仓库,MIT)功能不受影响;企业版以订阅方式提供,签发离线 license。
了解详情请联系下方微信(备注:go-wind-uba-enterprise)。

---

## 联系我们

- 微信个人号：yang_lin_bo（备注：go-wind-uba）

---

## 开源许可

本项目基于 [MIT License](LICENSE) 开源。

## 致谢

[![JetBrains](https://resources.jetbrains.com/storage/products/company/brand/logos/jb_beam.svg)](https://jb.gg/OpenSource)

感谢 JetBrains 提供的免费 GoLand & WebStorm 开源许可。
