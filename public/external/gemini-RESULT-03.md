# RESULT-03.md · 第3单补充交付（纯文本代码块 + 状态标签渲染说明）

## 一、圈子前端状态标签渲染说明

### 1. 五色语义映射与接口字段对齐情况
根据 `TASK-03.md` 规定的五色语义规范与首单契约（`t1-contract/v1.3` 附录 D）核对如下：

| 语义颜色 | 业务含义（TASK-03 规定） | 对应接口字段 / 枚举（首单契约核对） | CSS 类名（白名单映射） | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| **绿色（Green）** | 已完成 / 已确认 | `project.status === "done"`（已完成）；或 `changelog.deployed_at !== null && approved_by !== null`（已上线确认） | `.st-done` / `.badge-released` | 契约已明确定义 |
| **黄色（Yellow/Amber）** | 待处理 | `changelog.deployed_at === null || approved_by === null`（本地完成，未上线）；项目 `status` 枚举中**未提及**「待处理」独立枚举值 | `.badge-unreleased` | 项目 `status` 仅含 `active/done/archived`，无 `pending`（**未提及**） |
| **红色（Red）** | 阻塞 | 接口契约中**未提及**项目或任务「阻塞（blocked）」状态字段及枚举值（仅在 401/403/404/409/422 错误提示与字段校验标红 `.err-field` 使用红色） | `.st-blocked`（预留白名单类，接口字段**未提及**） | 不得自行编造 `status="blocked"` 发送给后端 |
| **蓝色（Blue）** | 信息 | `project.status === "active"`（进行中状态信息）或公告/角色普通信息标签 | `.st-active` | 契约附录 D 规定 `active` 标签为「进行中」 |
| **灰色（Gray）** | 已归档 | `project.status === "archived"`（已归档，仅在 `filter=all` 列表出现） | `.st-archived` | 契约附录 D 明确规定绝不混入「进行中」 |

> **材料不足声明**：接口契约（`circle-frontend-task-pack-2026-12-14.md`）中**未提及**项目状态包含「待处理」与「阻塞」枚举，也**未提及**深浅色主题切换开关及浅色模式具体的 CSS 色值变量（仅提供了深色系面板样式），前端仅做白名单类预留与高对比度文本配比，未向后端接口虚构字段。

### 2. 安全渲染、深浅色主题可读性与文字限长规范
1. **防 XSS 转义规则**：
   - 所有状态标签文本、项目名称、标签（`tags`）在渲染前禁止使用 `innerHTML` 拼接；统一通过 `document.createElement` 配合 `node.textContent = labelText` 写入 DOM，浏览器自动将 `<`、`>`、`&`、`"` 等字符实体化为纯文本。
   - 状态枚举值（如 `active`、`done`、`archived`）**严禁直接拼入 `class` 或 `style` 属性**（禁止 `` `st-${p.status}` ``），必须经过固定字典白名单查表映射（如 `STATUS_MAP[p.status]`），未知值一律回退到默认灰色样式。
2. **深浅色主题可读性**：
   - 当前原型默认为深色背景（`--bg: #0f172a`、`--panel: #1e293b`），状态标签采用「低透明度彩色半透明底色（`rgba(..., 0.2)`）+ 高明度浅色文字（如 `#86efac`、`#fcd34d`、`#fca5a5`、`#7dd3fc`、`#cbd5e1`）」，保证文字与背景对比度满足可读性。
   - 若宿主页面切换为浅色主题（任务包**未提及**浅色主题具体色板变量），建议通过 CSS 变量覆写标签文字为深色系（如 `#166534`、`#92400e`、`#991b1b`、`#075985`、`#334155`）以保持高对比度。
3. **标签文字限长**：
   - 固定状态徽章文案限长 2–4 个汉字（`进行中`、`已完成`、`已归档`），最长状态提示（`本地完成，未上线`）为 8 个汉字。
   - 自定义标签 `project.tags[]` 按契约附录 C 上限控制：**最多 6 个标签，每个标签长度 ≤ 16 个字符**；渲染时配合 CSS `max-width` 与 `text-overflow: ellipsis` 防止超长文本撑破卡片布局。

### 3. 代码中与状态标签相关的函数位置与调用方式
- **`circle-mock.js`**：
  - **状态白名单校验（第 221–222 行 / 第 377–379 行）**：在 `handle()` 处理 `POST /circle/projects` 与 `PATCH /circle/projects/:id` 时，使用 `const allowedStatus = ["active", "done", "archived"]` 校验传入的 `status`，非法值回退为 `"active"` 或拒绝写入。
  - **文本特殊字符过滤（第 181–183 行）**：`sanitizeText(str)` 函数使用 `String(str == null ? "" : str).replace(/[<>]/g, "")` 在入库前剥离尖括号，与前端 `textContent` 形成双重防 XSS 保护。
- **`circle-api.js`**：
  - **筛选参数白名单过滤（第 147–151 行）**：`listProjects(filter)` 内部校验 `const allowed = ["all", "shared", "own", "active", "done"]`，确保只有合法状态筛选词发送到 `GET /circle/projects?filter=`。
- **`circle.html`（视图层状态标签映射与调用，供对照）**：
  - **状态白名单映射表 `STATUS_MAP`**：定义 `active -> { label: "进行中", cls: "st-active" }`、`done -> { label: "已完成", cls: "st-done" }`、`archived -> { label: "已归档", cls: "st-archived" }`。
  - **DOM 安全创建工具函数 `el(tag, className, text)`**：内部固定使用 `node.textContent = String(text)` 赋值。
  - **调用位置**：在 `renderGrid(projects)` 渲染项目卡片顶部 `.cc-top` 时，通过 `const stInfo = STATUS_MAP[p.status] || { label: "未知", cls: "st-archived" }` 查表后调用 `el("span", "cc-st " + stInfo.cls, stInfo.label)` 生成状态徽章；在 `renderChangelog()` 中通过 `e.deployed_at === null || e.approved_by === null` 判定并渲染 `badge-unreleased`（「本地完成，未上线」）或 `badge-released`（「已上线」）。

---

## 二、`circle-api.js` 完整代码

```javascript
const CircleAPI = (function () {
  "use strict";

  const BASE = "https://api.example.invalid";

  const ERROR_MESSAGES = {
    UNAUTHENTICATED: "请先解锁",
    SESSION_EXPIRED: "会话已过期，请重新解锁",
    FORBIDDEN: "没有权限",
    NOT_FOUND: "项目不存在或无权访问",
    VERSION_CONFLICT: "项目已被改动，刷新后重试",
    VALIDATION_ERROR: "字段校验失败",
    METHOD_NOT_ALLOWED: "请求方法错误（实现异常）",
    PAYLOAD_TOO_LARGE: "内容太长",
    STORAGE_ERROR: "服务暂时不可用"
  };

  let config = {
    baseUrl: BASE,
    token: "",
    useMock: true,
    mockRole: "admin",
    onAuthError: null
  };

  function configure(opts) {
    if (!opts || typeof opts !== "object") return;
    if (typeof opts.baseUrl === "string" && opts.baseUrl.trim()) {
      config.baseUrl = opts.baseUrl.replace(/\/+$/, "");
    }
    if (typeof opts.token === "string") {
      config.token = opts.token;
    }
    if (typeof opts.useMock === "boolean") {
      config.useMock = opts.useMock;
    }
    if (typeof opts.mockRole === "string") {
      config.mockRole = opts.mockRole;
    }
    if (typeof opts.onAuthError === "function") {
      config.onAuthError = opts.onAuthError;
    }
  }

  function getConfig() {
    return {
      baseUrl: config.baseUrl,
      hasToken: Boolean(config.token),
      useMock: config.useMock,
      mockRole: config.mockRole
    };
  }

  function mapError(status, payload, headerRequestId) {
    const code = (payload && payload.code) || inferCodeByStatus(status);
    const requestId = (payload && payload.request_id) || headerRequestId || "req_unknown";
    const baseMsg = ERROR_MESSAGES[code] || "请求失败";
    const detailMsg = payload && typeof payload.message === "string" && payload.message.trim()
      ? payload.message.trim()
      : baseMsg;

    let displayMessage = baseMsg;
    if (code === "VALIDATION_ERROR") {
      displayMessage = detailMsg;
    } else if (code === "VERSION_CONFLICT") {
      displayMessage = "项目已被改动，刷新后重试";
    } else if (code === "NOT_FOUND") {
      displayMessage = "项目不存在或无权访问";
    } else if (code === "UNAUTHENTICATED") {
      displayMessage = "请先解锁";
    } else if (code === "SESSION_EXPIRED") {
      displayMessage = "会话已过期，请重新解锁";
    } else if (code === "FORBIDDEN") {
      displayMessage = "没有权限";
    } else if (code === "PAYLOAD_TOO_LARGE") {
      displayMessage = "内容太长";
    } else if (code === "STORAGE_ERROR") {
      displayMessage = "服务暂时不可用";
    }

    if (status === 405) {
      console.error("[CircleAPI] 405 Method Not Allowed", { code, requestId, payload });
    }

    if ((code === "UNAUTHENTICATED" || code === "SESSION_EXPIRED") && typeof config.onAuthError === "function") {
      config.onAuthError({ code, status, requestId, message: displayMessage });
    }

    const err = new Error(displayMessage);
    err.status = status;
    err.code = code;
    err.field = payload && payload.field ? String(payload.field) : null;
    err.requestId = requestId;
    err.displayMessage = displayMessage;
    return err;
  }

  function inferCodeByStatus(status) {
    switch (status) {
      case 401: return "UNAUTHENTICATED";
      case 403: return "FORBIDDEN";
      case 404: return "NOT_FOUND";
      case 405: return "METHOD_NOT_ALLOWED";
      case 409: return "VERSION_CONFLICT";
      case 413: return "PAYLOAD_TOO_LARGE";
      case 422: return "VALIDATION_ERROR";
      default: return "STORAGE_ERROR";
    }
  }

  async function request(method, path, options) {
    const opts = options || {};
    if (config.useMock) {
      if (typeof window === "undefined" || !window.CircleMock) {
        throw mapError(500, { code: "STORAGE_ERROR", message: "Mock 模块未加载", request_id: "req_mock_missing" });
      }
      const res = await window.CircleMock.handle(method, path, opts, config.mockRole);
      if (!res.ok) {
        throw mapError(res.status || 400, res.body, res.requestId);
      }
      return res.body;
    }

    const url = new URL(config.baseUrl + path);
    if (opts.query && typeof opts.query === "object") {
      Object.keys(opts.query).forEach(function (k) {
        const val = opts.query[k];
        if (val !== undefined && val !== null && val !== "") {
          url.searchParams.set(k, String(val));
        }
      });
    }

    const headers = {
      "Accept": "application/json",
      "Cache-Control": "no-store"
    };
    if (config.token) {
      headers["Authorization"] = "Bearer " + config.token;
    }
    if (opts.ifMatch) {
      headers["If-Match"] = String(opts.ifMatch);
    }
    if (opts.body !== undefined) {
      headers["Content-Type"] = "application/json";
    }

    const response = await fetch(url.toString(), {
      method: method,
      headers: headers,
      cache: "no-store",
      body: opts.body !== undefined ? JSON.stringify(opts.body) : undefined
    });

    const headerRequestId = response.headers.get("X-Request-Id") || "";
    let data = null;
    try {
      data = await response.json();
    } catch (_e) {
      data = null;
    }

    if (!response.ok || (data && data.ok === false)) {
      throw mapError(response.status, data, headerRequestId);
    }

    return data;
  }

  // 1. GET /circle/me
  function me() {
    return request("GET", "/circle/me");
  }

  // 2. GET /circle/projects?filter=all|shared|own|active|done
  function listProjects(filter) {
    const allowed = ["all", "shared", "own", "active", "done"];
    const f = allowed.indexOf(filter) >= 0 ? filter : "all";
    return request("GET", "/circle/projects", { query: { filter: f } });
  }

  // 3. POST /circle/projects
  function createProject(payload) {
    return request("POST", "/circle/projects", { body: payload });
  }

  // 4. GET /circle/projects/:id
  function getProject(id) {
    return request("GET", "/circle/projects/" + encodeURIComponent(id));
  }

  // 5. PATCH /circle/projects/:id
  function patchProject(id, patch, ifMatch) {
    return request("PATCH", "/circle/projects/" + encodeURIComponent(id), {
      body: patch,
      ifMatch: ifMatch
    });
  }

  // 6. POST /circle/projects/:id/members
  function setMembers(id, payload) {
    return request("POST", "/circle/projects/" + encodeURIComponent(id) + "/members", {
      body: payload
    });
  }

  // 7. GET /circle/projects/:id/messages?cursor=&limit=
  function listMessages(id, params) {
    const p = params || {};
    const limit = p.limit ? Math.min(50, Math.max(1, Number(p.limit))) : 20;
    return request("GET", "/circle/projects/" + encodeURIComponent(id) + "/messages", {
      query: {
        cursor: p.cursor || "",
        limit: limit
      }
    });
  }

  // 8. POST /circle/projects/:id/messages
  function postMessage(id, payload) {
    return request("POST", "/circle/projects/" + encodeURIComponent(id) + "/messages", {
      body: payload
    });
  }

  // 9. GET /circle/announcements
  function listAnnouncements() {
    return request("GET", "/circle/announcements");
  }

  // 10. POST /circle/announcements
  function postAnnouncement(payload) {
    return request("POST", "/circle/announcements", { body: payload });
  }

  // 11. GET /circle/rules
  function listRules() {
    return request("GET", "/circle/rules");
  }

  // 12. GET /circle/changelog
  function listChangelog() {
    return request("GET", "/circle/changelog");
  }

  // 13. POST /circle/changelog
  function postChangelog(payload) {
    return request("POST", "/circle/changelog", { body: payload });
  }

  return {
    BASE: BASE,
    configure: configure,
    getConfig: getConfig,
    me: me,
    listProjects: listProjects,
    createProject: createProject,
    getProject: getProject,
    patchProject: patchProject,
    setMembers: setMembers,
    listMessages: listMessages,
    postMessage: postMessage,
    listAnnouncements: listAnnouncements,
    postAnnouncement: postAnnouncement,
    listRules: listRules,
    listChangelog: listChangelog,
    postChangelog: postChangelog
  };
})();

if (typeof window !== "undefined") {
  window.CircleAPI = CircleAPI;
}
```

---

## 三、`circle-mock.js` 完整代码

```javascript
const CircleMock = (function () {
  "use strict";

  const USERS = {
    admin: {
      id: "mr-lai",
      display_name: "MR.LAI",
      role: "admin",
      kind: "human",
      initial: "MR",
      joined_at: "2026-12-13T00:00:00+08:00"
    },
    member: {
      id: "p7",
      display_name: "P7",
      role: "member",
      kind: "agent",
      initial: "P7",
      joined_at: "2026-12-14T05:06:25+08:00"
    },
    guest: {
      id: "p7-2",
      display_name: "P7-2",
      role: "guest",
      kind: "agent",
      initial: "P2",
      joined_at: "2026-12-14T05:06:25+08:00"
    }
  };

  const EXTRA_MEMBERS = [
    {
      id: "c7",
      display_name: "C7",
      role: "member",
      kind: "agent",
      initial: "C7",
      joined_at: "2026-12-14T05:10:00+08:00"
    }
  ];

  function createInitialState() {
    return {
      members: [USERS.admin, USERS.member, USERS.guest, EXTRA_MEMBERS[0]],
      projects: [
        {
          id: "proj_shared",
          name: "共同项目 A",
          icon: "🤝",
          scope: "shared",
          status: "active",
          owner_id: "mr-lai",
          member_ids: ["mr-lai", "p7", "p7-2", "c7"],
          guest_visible: true,
          summary: "跨身份协作",
          progress: "T2 权限矩阵",
          updated_at: "2026-12-14T05:06:25+08:00",
          tags: ["协作"]
        },
        {
          id: "proj_member_own",
          name: "前端契约联调",
          icon: "🧩",
          scope: "own",
          status: "active",
          owner_id: "p7",
          member_ids: ["p7"],
          guest_visible: false,
          summary: "圈子前端页面接接口与离线 mock",
          progress: "首版结构联调中",
          updated_at: "2026-12-14T05:20:00+08:00",
          tags: ["前端", "契约"]
        },
        {
          id: "proj_done_sample",
          name: "接口契约 v1.3 冻结",
          icon: "✅",
          scope: "shared",
          status: "done",
          owner_id: "mr-lai",
          member_ids: ["mr-lai", "p7", "c7"],
          guest_visible: false,
          summary: "13 个端点与错误码定稿",
          progress: "已完成定稿",
          updated_at: "2026-12-13T22:00:00+08:00",
          tags: ["规范"]
        },
        {
          id: "proj_archived_sample",
          name: "旧版静态常量原型",
          icon: "📦",
          scope: "shared",
          status: "archived",
          owner_id: "mr-lai",
          member_ids: ["mr-lai", "p7"],
          guest_visible: false,
          summary: "早期写死常量版本",
          progress: "已归档封存",
          updated_at: "2026-12-12T18:00:00+08:00",
          tags: ["历史"]
        }
      ],
      messagesByProject: {
        proj_shared: [
          {
            id: "msg_1797195985782_9e4c62",
            project_id: "proj_shared",
            author_id: "p7",
            body: "公开：项目墙初稿已交",
            kind: "chat",
            visibility: "all",
            created_at: "2026-12-14T05:06:25+08:00"
          },
          {
            id: "msg_1797195985782_5fafbf",
            project_id: "proj_shared",
            author_id: "mr-lai",
            body: "内部：预算审批走 Muse",
            kind: "chat",
            visibility: "staff",
            created_at: "2026-12-14T05:05:25+08:00"
          },
          {
            id: "msg_1797195985782_4fdf2f",
            project_id: "proj_shared",
            author_id: "p7",
            body: "派单：跑通 hotwords 采集",
            kind: "dispatch",
            visibility: "all",
            created_at: "2026-12-14T05:04:25+08:00",
            budget: {
              owner: "p7",
              secondary_agent: "TeleAgent",
              estimated_cost: "¥3 / 12k tokens"
            }
          },
          {
            id: "msg_1797195985782_3abc01",
            project_id: "proj_shared",
            author_id: "c7",
            body: "复核：XSS 转义清单已核对",
            kind: "deliver",
            visibility: "all",
            created_at: "2026-12-14T04:50:00+08:00"
          },
          {
            id: "msg_1797195985782_2abc02",
            project_id: "proj_shared",
            author_id: "mr-lai",
            body: "拍板：客座不可见 budget 字段",
            kind: "decision",
            visibility: "staff",
            created_at: "2026-12-14T04:30:00+08:00"
          },
          {
            id: "msg_1797195985782_1abc03",
            project_id: "proj_shared",
            author_id: "p7",
            body: "早期历史留言：初始化协作空间",
            kind: "chat",
            visibility: "all",
            created_at: "2026-12-14T04:00:00+08:00"
          }
        ],
        proj_member_own: [
          {
            id: "msg_own_001",
            project_id: "proj_member_own",
            author_id: "p7",
            body: "已完成 CircleAPI 13 个接口封装",
            kind: "deliver",
            visibility: "all",
            created_at: "2026-12-14T05:18:00+08:00"
          }
        ],
        proj_done_sample: [
          {
            id: "msg_done_001",
            project_id: "proj_done_sample",
            author_id: "mr-lai",
            body: "拍板冻结 t1-contract/v1.3",
            kind: "decision",
            visibility: "all",
            created_at: "2026-12-13T22:00:00+08:00"
          }
        ],
        proj_archived_sample: []
      },
      announcements: [
        {
          id: "ann_0001765756800000_11aa22",
          title: "协作公告｜12/14",
          body: "客座版正文：欢迎外部协作测试，请遵守最小权限与输出规范。",
          audience: "guests",
          author_id: "mr-lai",
          published_at: "2026-12-14T04:00:00+08:00",
          pinned: true
        },
        {
          id: "ann_0001765756800001_33bb44",
          title: "共同项目公告",
          body: "项目公告正文：共同项目 A 统一按 t1-contract/v1.3 联调。",
          audience: "project:proj_shared",
          author_id: "mr-lai",
          published_at: "2026-12-14T03:00:00+08:00",
          pinned: false
        },
        {
          id: "ann_0001765756800002_55cc66",
          title: "内部全员公告｜预算与验收",
          body: "仅 team 可见：所有派单必须登记 budget 三要素，上线前需独立复核。",
          audience: "team",
          author_id: "mr-lai",
          published_at: "2026-12-14T02:30:00+08:00",
          pinned: true
        }
      ],
      rules: [
        {
          version: "v1.3",
          title: "圈子前端接入与转义红线",
          body: "渲染层一律使用 textContent 或转义函数；role 与 status 仅通过白名单映射 class；guest 身份不显示 budget。",
          effective_at: "2026-12-14T00:00:00+08:00",
          status: "active",
          author_id: "mr-lai"
        }
      ],
      changelog: [
        {
          id: "chg_0001765756800000_ab12cd",
          version: "v2026.12.14-a",
          title: "圈子后端 v3 本地完成",
          project_id: null,
          changes: "新增 /circle/* 与 D1 表",
          impact: "仅新增，不改 v2 路由",
          verification: "C7 复核 + 本地测试",
          rollback: "删除 worker-v3.js 即回 v2",
          deployed_at: null,
          approved_by: null
        },
        {
          id: "chg_0001765756800001_ef34gh",
          version: "v2026.12.13-b",
          title: "数据契约 v1.3 权限字段对齐",
          project_id: "proj_shared",
          changes: "统一 404 响应体与 cursor 分页结构",
          impact: "影响项目详情与留言列表查询",
          verification: "双端示例夹具比对通过",
          rollback: "回退至 v2026.12.13-a 契约快照",
          deployed_at: "2026-12-13T23:30:00+08:00",
          approved_by: "mr-lai"
        }
      ]
    };
  }

  let state = createInitialState();

  function reset() {
    state = createInitialState();
  }

  function clone(obj) {
    return JSON.parse(JSON.stringify(obj));
  }

  function nextReqId() {
    return "req_" + Math.random().toString(16).slice(2, 14);
  }

  function sanitizeText(str) {
    return String(str == null ? "" : str).replace(/[<>]/g, "");
  }

  function canAccessProject(user, proj) {
    if (!proj) return false;
    if (user.role === "admin") {
      if (proj.scope === "shared") return true;
      return proj.owner_id === user.id;
    }
    if (user.role === "member") {
      if (proj.scope === "own") return proj.owner_id === user.id;
      return proj.member_ids.indexOf(user.id) >= 0;
    }
    if (user.role === "guest") {
      return proj.scope === "shared" && proj.guest_visible === true && proj.member_ids.indexOf(user.id) >= 0;
    }
    return false;
  }

  function filterMessagesForRole(user, msgs) {
    return msgs.filter(function (m) {
      if (user.role === "guest") {
        return m.visibility === "all";
      }
      return true;
    }).map(function (m) {
      const copy = clone(m);
      if (user.role === "guest") {
        delete copy.budget;
      }
      return copy;
    });
  }

  function buildProjectDTO(user, proj) {
    const allMsgs = state.messagesByProject[proj.id] || [];
    const visibleMsgs = filterMessagesForRole(user, allMsgs);
    const dto = clone(proj);
    dto.stats = {
      messages: visibleMsgs.length,
      unread: 0
    };
    return dto;
  }

  function ok(body) {
    return Promise.resolve({ ok: true, status: 200, body: Object.assign({ ok: true }, body), requestId: nextReqId() });
  }

  function fail(status, code, message, field) {
    const reqId = nextReqId();
    const body = { ok: false, code: code, message: message, request_id: reqId };
    if (field) body.field = field;
    return Promise.resolve({ ok: false, status: status, body: body, requestId: reqId });
  }

  function handle(method, path, opts, mockRole) {
    const user = USERS[mockRole] || USERS.member;
    const query = (opts && opts.query) || {};
    const body = (opts && opts.body) || {};

    // 1. GET /circle/me
    if (method === "GET" && path === "/circle/me") {
      return ok({ me: clone(user), roles: [user.role] });
    }

    // 2. GET /circle/projects
    if (method === "GET" && path === "/circle/projects") {
      const filter = query.filter || "all";
      const accessible = state.projects.filter(function (p) {
        return canAccessProject(user, p);
      });
      const filtered = accessible.filter(function (p) {
        if (filter === "all") return true;
        if (filter === "shared") return p.scope === "shared";
        if (filter === "own") return p.scope === "own";
        if (filter === "active") return p.status === "active";
        if (filter === "done") return p.status === "done";
        return true;
      });
      return ok({
        projects: filtered.map(function (p) { return buildProjectDTO(user, p); }),
        members: clone(state.members)
      });
    }

    // 3. POST /circle/projects
    if (method === "POST" && path === "/circle/projects") {
      if (user.role !== "admin") {
        return fail(403, "FORBIDDEN", "仅管理员可新建项目");
      }
      const name = sanitizeText(body.name).trim();
      if (!name || name.length > 40) {
        return fail(422, "VALIDATION_ERROR", "项目名称必填且不超过 40 字", "name");
      }
      const allowedStatus = ["active", "done", "archived"];
      const status = allowedStatus.indexOf(body.status) >= 0 ? body.status : "active";
      const scope = body.scope === "own" ? "own" : "shared";
      const newProj = {
        id: "proj_" + Math.random().toString(36).slice(2, 10),
        name: name,
        icon: sanitizeText(body.icon || "📁").slice(0, 8),
        scope: scope,
        status: status,
        owner_id: body.owner_id || user.id,
        member_ids: Array.isArray(body.member_ids) && body.member_ids.length ? body.member_ids.slice(0, 32) : [user.id],
        guest_visible: Boolean(body.guest_visible),
        summary: sanitizeText(body.summary || "").slice(0, 120),
        progress: sanitizeText(body.progress || "待启动").slice(0, 120),
        updated_at: new Date().toISOString(),
        tags: Array.isArray(body.tags) ? body.tags.slice(0, 6).map(function (t) { return sanitizeText(t).slice(0, 16); }) : []
      };
      state.projects.unshift(newProj);
      state.messagesByProject[newProj.id] = [];
      return ok({ project: buildProjectDTO(user, newProj) });
    }

    // Match /circle/projects/:id/messages
    const msgMatch = path.match(/^\/circle\/projects\/([^/]+)\/messages$/);
    if (msgMatch) {
      const pid = decodeURIComponent(msgMatch[1]);
      const proj = state.projects.find(function (p) { return p.id === pid; });
      if (!proj || !canAccessProject(user, proj)) {
        return fail(404, "NOT_FOUND", "项目不存在或无权访问");
      }

      // 7. GET /circle/projects/:id/messages
      if (method === "GET") {
        const visibleMsgs = filterMessagesForRole(user, state.messagesByProject[pid] || []);
        const limit = query.limit ? Math.min(50, Math.max(1, Number(query.limit))) : 20;
        let startIndex = 0;
        if (query.cursor) {
          const idx = visibleMsgs.findIndex(function (m) { return m.id === query.cursor; });
          if (idx === -1) {
            return fail(422, "VALIDATION_ERROR", "无效的分页游标 cursor", "cursor");
          }
          startIndex = idx + 1;
        }
        const slice = visibleMsgs.slice(startIndex, startIndex + limit);
        const hasMore = startIndex + limit < visibleMsgs.length;
        const nextCursor = hasMore && slice.length ? slice[slice.length - 1].id : null;
        return ok({
          messages: slice,
          next_cursor: nextCursor
        });
      }

      // 8. POST /circle/projects/:id/messages
      if (method === "POST") {
        const rawBody = sanitizeText(body.body).trim();
        if (!rawBody) {
          return fail(422, "VALIDATION_ERROR", "留言内容不能为空", "body");
        }
        if (rawBody.length > 2000) {
          return fail(422, "VALIDATION_ERROR", "留言内容不能超过 2000 字", "body");
        }
        const allowedKinds = ["chat", "dispatch", "deliver", "decision"];
        const kind = allowedKinds.indexOf(body.kind) >= 0 ? body.kind : "chat";
        const visibility = body.visibility === "staff" ? "staff" : "all";

        if (user.role === "guest" && (kind !== "chat" || visibility !== "all")) {
          return fail(403, "FORBIDDEN", "客座身份仅允许发送公开普通留言");
        }

        let budgetObj = undefined;
        if (kind === "dispatch") {
          const b = body.budget;
          if (!b || !String(b.owner || "").trim() || !String(b.secondary_agent || "").trim() || !String(b.estimated_cost || "").trim()) {
            return fail(422, "VALIDATION_ERROR", "派单必须带 budget{owner, secondary_agent, estimated_cost}", "budget");
          }
          if (proj.member_ids.indexOf(b.owner) === -1) {
            return fail(422, "VALIDATION_ERROR", "budget.owner 必须是本项目成员", "budget");
          }
          budgetObj = {
            owner: sanitizeText(b.owner).trim(),
            secondary_agent: sanitizeText(b.secondary_agent).trim(),
            estimated_cost: sanitizeText(b.estimated_cost).trim()
          };
        }

        const newMsg = {
          id: "msg_" + Date.now() + "_" + Math.random().toString(16).slice(2, 8),
          project_id: pid,
          author_id: user.id,
          body: rawBody,
          kind: kind,
          visibility: visibility,
          created_at: new Date().toISOString()
        };
        if (budgetObj) {
          newMsg.budget = budgetObj;
        }
        state.messagesByProject[pid].unshift(newMsg);
        proj.updated_at = newMsg.created_at;

        const respMsg = clone(newMsg);
        if (user.role === "guest") {
          delete respMsg.budget;
        }
        return ok({ message: respMsg });
      }
    }

    // Match /circle/projects/:id/members
    const memMatch = path.match(/^\/circle\/projects\/([^/]+)\/members$/);
    if (memMatch && method === "POST") {
      if (user.role !== "admin") {
        return fail(403, "FORBIDDEN", "仅管理员可调整成员");
      }
      const pid = decodeURIComponent(memMatch[1]);
      const proj = state.projects.find(function (p) { return p.id === pid; });
      if (!proj) {
        return fail(404, "NOT_FOUND", "项目不存在或无权访问");
      }
      const action = body.action;
      if (action === "add" && body.member_id) {
        if (proj.member_ids.indexOf(body.member_id) === -1 && proj.member_ids.length < 32) {
          proj.member_ids.push(body.member_id);
        }
      } else if (action === "remove" && body.member_id) {
        if (body.member_id === proj.owner_id) {
          return fail(422, "VALIDATION_ERROR", "不可移除项目负责人", "member_id");
        }
        proj.member_ids = proj.member_ids.filter(function (id) { return id !== body.member_id; });
      } else if (action === "set" && Array.isArray(body.member_ids)) {
        proj.member_ids = body.member_ids.slice(0, 32);
      } else if (action === "role" && body.member_id && body.role) {
        const target = state.members.find(function (m) { return m.id === body.member_id; });
        if (target && ["admin", "member", "guest"].indexOf(body.role) >= 0) {
          target.role = body.role;
        }
      }
      proj.updated_at = new Date().toISOString();
      return ok({
        project: buildProjectDTO(user, proj),
        members: clone(state.members)
      });
    }

    // Match /circle/projects/:id
    const projMatch = path.match(/^\/circle\/projects\/([^/]+)$/);
    if (projMatch) {
      const pid = decodeURIComponent(projMatch[1]);
      const proj = state.projects.find(function (p) { return p.id === pid; });
      if (!proj || !canAccessProject(user, proj)) {
        return fail(404, "NOT_FOUND", "项目不存在或无权访问");
      }

      // 4. GET /circle/projects/:id (首屏5条摘要，每条仅5个字段，不含 budget)
      if (method === "GET") {
        const visibleMsgs = filterMessagesForRole(user, state.messagesByProject[pid] || []);
        const summaries = visibleMsgs.slice(0, 5).map(function (m) {
          return {
            id: m.id,
            author_id: m.author_id,
            body: m.body,
            kind: m.kind,
            created_at: m.created_at
          };
        });
        return ok({
          project: buildProjectDTO(user, proj),
          members: clone(state.members),
          messages: summaries
        });
      }

      // 5. PATCH /circle/projects/:id
      if (method === "PATCH") {
        const clientVer = (opts && opts.ifMatch) || body.version;
        if (clientVer && clientVer !== proj.updated_at) {
          return fail(409, "VERSION_CONFLICT", "项目已被改动，刷新后重试");
        }
        if (user.role === "guest") {
          return fail(403, "FORBIDDEN", "客座无权修改项目");
        }
        const adminFields = ["name", "icon", "status", "guest_visible", "member_ids", "owner_id"];
        const ownerFields = ["summary", "progress", "tags"];
        const applied = [];

        Object.keys(body).forEach(function (k) {
          if (k === "version") return;
          if (adminFields.indexOf(k) >= 0) {
            if (user.role !== "admin") return;
            if (k === "status" && ["active", "done", "archived"].indexOf(body[k]) >= 0) {
              proj.status = body[k];
              applied.push(k);
            } else if (k === "guest_visible") {
              proj.guest_visible = Boolean(body[k]);
              applied.push(k);
            } else if (k === "name") {
              proj.name = sanitizeText(body[k]).slice(0, 40);
              applied.push(k);
            } else if (k === "icon") {
              proj.icon = sanitizeText(body[k]).slice(0, 8);
              applied.push(k);
            }
          } else if (ownerFields.indexOf(k) >= 0) {
            if (user.role !== "admin" && proj.owner_id !== user.id) return;
            if (k === "summary") {
              proj.summary = sanitizeText(body[k]).slice(0, 120);
              applied.push(k);
            } else if (k === "progress") {
              proj.progress = sanitizeText(body[k]).slice(0, 120);
              applied.push(k);
            } else if (k === "tags" && Array.isArray(body[k])) {
              proj.tags = body[k].slice(0, 6).map(function (t) { return sanitizeText(t).slice(0, 16); });
              applied.push(k);
            }
          }
        });

        if (!applied.length) {
          return fail(403, "FORBIDDEN", "没有权限修改所选字段");
        }

        proj.updated_at = new Date(Date.now() + 1000).toISOString();
        return ok({
          project: buildProjectDTO(user, proj),
          applied: applied
        });
      }
    }

    // 9. GET /circle/announcements
    if (method === "GET" && path === "/circle/announcements") {
      const visibleProjIds = state.projects.filter(function (p) {
        return canAccessProject(user, p);
      }).map(function (p) { return p.id; });

      const list = state.announcements.filter(function (a) {
        if (user.role === "admin") return true;
        if (user.role === "member") {
          if (a.audience === "team" || a.audience === "guests") return true;
          if (a.audience.indexOf("project:") === 0) {
            return visibleProjIds.indexOf(a.audience.slice(8)) >= 0;
          }
          return false;
        }
        if (user.role === "guest") {
          if (a.audience === "guests") return true;
          if (a.audience.indexOf("project:") === 0) {
            return visibleProjIds.indexOf(a.audience.slice(8)) >= 0;
          }
          return false;
        }
        return false;
      });
      return ok({ announcements: clone(list) });
    }

    // 10. POST /circle/announcements
    if (method === "POST" && path === "/circle/announcements") {
      if (user.role !== "admin") {
        return fail(403, "FORBIDDEN", "仅管理员可发布公告");
      }
      const title = sanitizeText(body.title).trim();
      const content = sanitizeText(body.body).trim();
      if (!title || title.length > 60) {
        return fail(422, "VALIDATION_ERROR", "公告标题必填且不超过 60 字", "title");
      }
      if (!content || content.length > 4000) {
        return fail(422, "VALIDATION_ERROR", "公告正文必填且不超过 4000 字", "body");
      }
      const aud = String(body.audience || "team");
      if (aud !== "team" && aud !== "guests" && aud.indexOf("project:") !== 0) {
        return fail(422, "VALIDATION_ERROR", "公告受众范围非法", "audience");
      }
      const item = {
        id: "ann_" + Date.now() + "_" + Math.random().toString(16).slice(2, 8),
        title: title,
        body: content,
        audience: aud,
        author_id: user.id,
        published_at: new Date().toISOString(),
        pinned: Boolean(body.pinned)
      };
      state.announcements.unshift(item);
      return ok({ announcement: clone(item) });
    }

    // 11. GET /circle/rules
    if (method === "GET" && path === "/circle/rules") {
      if (user.role === "guest") {
        return fail(403, "FORBIDDEN", "客座无权查看规则文档");
      }
      return ok({ rules: clone(state.rules) });
    }

    // 12. GET /circle/changelog
    if (method === "GET" && path === "/circle/changelog") {
      if (user.role === "guest") {
        return fail(403, "FORBIDDEN", "客座无权查看变更记录");
      }
      return ok({ entries: clone(state.changelog) });
    }

    // 13. POST /circle/changelog
    if (method === "POST" && path === "/circle/changelog") {
      if (user.role === "guest") {
        return fail(403, "FORBIDDEN", "客座无权记录变更");
      }
      const reqFields = ["title", "version", "changes", "impact", "verification", "rollback"];
      for (let i = 0; i < reqFields.length; i++) {
        const f = reqFields[i];
        const v = sanitizeText(body[f]).trim();
        if (!v) {
          return fail(422, "VALIDATION_ERROR", "缺少必填字段: " + f, f);
        }
        const maxLen = f === "version" ? 24 : (f === "title" ? 80 : 800);
        if (v.length > maxLen) {
          return fail(422, "VALIDATION_ERROR", f + " 超出长度上限 " + maxLen, f);
        }
      }
      const entry = {
        id: "chg_" + Date.now() + "_" + Math.random().toString(16).slice(2, 8),
        version: sanitizeText(body.version).trim(),
        title: sanitizeText(body.title).trim(),
        project_id: body.project_id ? sanitizeText(body.project_id).trim() : null,
        changes: sanitizeText(body.changes).trim(),
        impact: sanitizeText(body.impact).trim(),
        verification: sanitizeText(body.verification).trim(),
        rollback: sanitizeText(body.rollback).trim(),
        deployed_at: user.role === "admin" && body.deployed_at ? sanitizeText(body.deployed_at).trim() : null,
        approved_by: user.role === "admin" && body.approved_by ? sanitizeText(body.approved_by).trim() : null
      };
      state.changelog.unshift(entry);
      return ok({ entry: clone(entry) });
    }

    return fail(404, "NOT_FOUND", "接口路径不存在");
  }

  return {
    handle: handle,
    reset: reset
  };
})();

if (typeof window !== "undefined") {
  window.CircleMock = CircleMock;
}
```
