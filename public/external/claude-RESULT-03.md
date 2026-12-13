# 项目圈子 · 契约定版（v1.0.0-rc1，待签字冻结）

状态：可提交签字的候选版，尚未冻结、未上线。字段名、类型、角色、枚举、HTTP 状态均为建议，待内部确认。材料没给的写「未提及」。

## ① 冻结版字段表

角色（建议统一口径）：O = owner（项目所有者）、M = member（共享项目成员）、G = guest（访客，仅限被授权范围）。「内部」表示不下发给任何角色。
服务端按角色白名单组装响应；表中没有某角色，就不下发该字段，而不是下发后由前端隐藏。

### 会话与登录

| 字段名 | 类型 | 必填 | 可见角色 | 说明 |
|---|---|---|---|---|
| session_id | string | 是 | 内部 | 会话凭据的承载与存储方式未提及 |
| user_id | string | 是 | 本人 | 服务端从会话取得，不信客户端传值 |
| role | enum: owner/member/guest | 是 | 本人 | 按项目计算，不是全局身份 |
| session_state | enum: active/locked/expired | 是 | 本人 | 服务端为准 |
| expires_at | datetime | 是 | 本人 | 有效期与续期规则未提及 |
| retry_after_seconds | integer | 登录锁定时必填 | 登录请求方 | 剩余锁定秒数 |
| client_epoch | integer | 是 | 仅前端内存 | 401、锁定、登出、切换账号、撤权时递增 |

### 项目

| 字段名 | 类型 | 必填 | 可见角色 | 说明 |
|---|---|---|---|---|
| project_id | string | 是 | O M G | 不可改 |
| title | string | 是 | O M G | 渲染前转义；长度上限未提及 |
| summary | string | 否 | O M G | 渲染前转义 |
| status | enum | 是 | O M G | 取值与流转图未提及 |
| visibility | enum: private/shared | 是 | O M | 建议取值；访客访问靠单独授权 |
| tags | string[] | 否 | O M G | 每个标签文字渲染前转义 |
| my_permissions | string[] | 是 | O M G | 只返回当前用户自己的权限 |
| version | integer | 是 | O M G | 更新时带回 |
| created_at / updated_at | datetime | 是 | O M G | 带时区 ISO 8601 |

### 成员与访客授权

| 字段名 | 类型 | 必填 | 可见角色 | 说明 |
|---|---|---|---|---|
| member.user_id | string | 是 | O M | 访客能否看成员列表未提及，默认不给 |
| member.display_name | string | 是 | O M | 渲染前转义 |
| member.role | enum: owner/member/guest | 是 | O M | 变更须授权 |
| guest_grant.user_id | string | 是 | O | 被授权访客 |
| guest_grant.scope_id | string | 是 | O | 「圈子」与「项目」的层级关系未提及 |

### 留言与派单

| 字段名 | 类型 | 必填 | 可见角色 | 说明 |
|---|---|---|---|---|
| message_id / project_id | string | 是 | 按 message.visibility | 服务端生成或取自路径 |
| author_id | string | 是 | O M | 取自会话 |
| author_name | string | 是 | 按 message.visibility | 渲染前转义 |
| body | string | 是 | 按 message.visibility | 纯文本，渲染前转义 |
| kind | enum: text/dispatch | 是 | 按 message.visibility | 建议取值 |
| visibility | enum: all/members | 是 | O M | all = O M G；members = O M。默认值建议 members |
| budget.estimated_cost | number | kind=dispatch 时必填 | O M | 每单预计消耗；单位未提及 |
| budget.limit | number | kind=dispatch 时必填（建议） | O M | 每单上限；超限处理未提及 |
| created_at | datetime | 是 | 按 message.visibility | 服务端生成 |

### 链接引用与变更记录

| 字段名 | 类型 | 必填 | 可见角色 | 说明 |
|---|---|---|---|---|
| link_id | string | 是 | O M G | 第一版不传二进制 |
| url | string | 是 | O M G | 建议仅 https |
| label | string | 是 | O M G | 渲染前转义 |
| changelog.entry_id | string | 是 | O M | 访客是否可见未提及，默认不给 |
| changelog.text | string | 是 | O M | 渲染前转义 |
| changelog.actor_name | string | 是 | O M | 渲染前转义 |
| changelog.created_at | datetime | 是 | O M | 服务端生成 |

## ② 错误码表

统一错误体：code、message、request_id；登录锁定另带 retry_after_seconds。前端只按 code 分支。

| HTTP | 错误码 | 触发条件 | 前端动作 |
|---|---|---|---|
| 401 | UNAUTHENTICATED | 私有接口无有效身份 | 立即切回锁定界面；清私有 DOM 与内存；epoch 递增；取消排队保存 |
| 401 | SESSION_EXPIRED | 会话过期 | 同上，并提示重新登录 |
| 401 | INVALID_CREDENTIALS | 登录凭据错误（建议项） | 停留登录界面，提示失败 |
| 403 | FORBIDDEN | 对象可见，但缺少该操作权限 | 提示无权限；重新拉取权限 |
| 404 | NOT_FOUND | 不存在，或对当前用户不可见 | 清该对象缓存与 DOM；提示「不存在或无权访问」 |
| 409 | VERSION_CONFLICT | 提交的 version 已过时 | 不覆盖；重新拉取，由用户确认后再提交 |
| 422 | VALIDATION_FAILED | 字段缺失或超限（建议项） | 标出字段，保留输入 |
| 423 | SESSION_LOCKED | 会话已锁定 | 同 401 清理；显示解锁入口 |
| 429 | LOGIN_LOCKED | 同一来源连续失败 5 次，锁 15 分钟 | 显示剩余时间；倒计时结束前禁用提交 |

旧 epoch 的响应（成功或错误）一律丢弃，避免旧请求写回数据或把新会话误锁。

## ③ 冻结流程

1. 草稿：契约线维护唯一一份文件。
2. 评审：接口、前端、测试线回复可实现、可测或阻塞项。
3. 独立复核：由非起草人复核并签字。
4. 拍板：权限与可见性规则由主人签字。
5. 冻结：集成者记录版本号、日期、签字，四线回执后开工。

版本号规则（建议）：主版本号.次版本号.修订号。
- 主版本：删字段、改名、改类型或语义、收紧必填、改权限或错误码。
- 次版本：新增可选字段，且不扩大任何角色的可见范围；扩大可见范围按主版本处理。
- 修订：只改说明文字。
- rc 版不算冻结；全部签字后才记为 v1.0.0。

解冻（建议，材料未提及具体人选）：任一线可申请，写明原因、字段、影响线、兼容性。集成者可解冻非权限类变更；涉权限、可见性、角色、预算可见范围的，只有主人可解冻。解冻期间受影响模块暂停合并；改稿后独立复核、升版本号、四线回执、测试线回归。

## ④ 已知问题落点

| # | 问题 | 字段 / 错误码 / 流程落点 | 验收要点 |
|---|---|---|---|
| 1 | 401 后残留与旧响应写回 | UNAUTHENTICATED、SESSION_EXPIRED、client_epoch | 延迟响应返回后，DOM 与内存仍为空 |
| 2 | 手动锁定后内存与自动保存 | session_state=locked、SESSION_LOCKED、client_epoch | 清内存、撤销定时与排队保存；服务端同步锁定并拒绝后续写入 |
| 3 | 登录失败锁定 | LOGIN_LOCKED、retry_after_seconds | 第 5 次连续失败起锁 15 分钟；服务端计数 |
| 4 | XSS 转义 | title、summary、tags、display_name、author_name、body、label、changelog.text、actor_name | 恶意输入只显示为文本；链接另做协议校验 |
| 5 | 访客隔离 | guest_grant、可见角色列、NOT_FOUND | 直接调接口拿不到未授权项目与白名单外字段 |
| 6 | 三处口径不一 | message.visibility、role 枚举、budget.estimated_cost 与 budget.limit | 本版给出统一建议；原分歧内容未提及，须由原各方确认 |

## 冻结前待关闭

- 角色枚举与权限矩阵、消息可见性默认值。
- 项目状态与流转图、长度上限、预算单位与超限处理。
- 「圈子」与「项目」的层级关系。
- 「同一来源」的定义、成功登录后失败计数是否清零。
- 手动锁定的服务端接口、解锁方式。
- 各签字角色的具体人选。
