
# 第3单交付：彩色状态标签组件与热词 JSON 格式

## 交付一：彩色状态标签组件

### 标记语法与规则

- [绿:文字]：绿色，表示已完成/已确认
- [黄:文字]：黄色，表示待处理
- [红:文字]：红色，表示阻塞
- [蓝:文字]：蓝色，表示信息
- [灰:文字]：灰色，表示已归档

先转义 HTML，再替换已知标记。标签文字最多 20 个 Unicode 码点；不支持嵌套。空文字、超长文字、含左方括号的嵌套候选、未知颜色均作为普通文本保留。

### 纯 JavaScript（无框架）

~~~js
const STATUS_COLORS = {
  "绿": "green", "黄": "yellow", "红": "red",
  "蓝": "blue", "灰": "gray"
};

function escapeHTML(value) {
  return String(value).replace(/[&<>"']/g, ch => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;",
    '"': "&quot;", "'": "&#39;"
  })[ch]);
}

function renderStatusTags(input) {
  // 安全顺序：先转义全部输入，再识别标签标记。
  const escaped = escapeHTML(input);

  return escaped.replace(/\[(绿|黄|红|蓝|灰):([^\]]*)\]/g,
    (whole, color, label) => {
      const length = Array.from(label).length;
      if (length === 0 || length > 20 || label.includes("[")) {
        return whole;
      }
      return '<span class="status-tag status-tag--' +
        STATUS_COLORS[color] + '" role="status">' +
        label + '</span>';
    }
  );
}

// 示例：将返回值写入专用容器，不要拼接不可信 HTML。
document.querySelector("#status-output").innerHTML =
  renderStatusTags("部署：[绿:已完成]；审核：[黄:待处理]");
~~~

### CSS 变量与深浅主题

~~~css
:root {
  --tag-green-bg: #e4f5e9; --tag-green-fg: #14532d;
  --tag-yellow-bg: #fff4cc; --tag-yellow-fg: #713f12;
  --tag-red-bg: #fee4e2; --tag-red-fg: #8f1d18;
  --tag-blue-bg: #e3efff; --tag-blue-fg: #174a8b;
  --tag-gray-bg: #eceff2; --tag-gray-fg: #374151;
}

[data-theme="dark"] {
  --tag-green-bg: #153d2a; --tag-green-fg: #b9f6ce;
  --tag-yellow-bg: #493711; --tag-yellow-fg: #ffe49a;
  --tag-red-bg: #512321; --tag-red-fg: #ffc2bd;
  --tag-blue-bg: #18375d; --tag-blue-fg: #c3ddff;
  --tag-gray-bg: #343b45; --tag-gray-fg: #e1e7ef;
}

.status-tag {
  display: inline-block;
  padding: 0.12em 0.55em;
  border: 1px solid currentColor;
  border-radius: 0.35rem;
  font-size: 0.875em;
  font-weight: 600;
  line-height: 1.5;
  vertical-align: baseline;
  white-space: nowrap;
}
.status-tag--green  { background: var(--tag-green-bg); color: var(--tag-green-fg); }
.status-tag--yellow { background: var(--tag-yellow-bg); color: var(--tag-yellow-fg); }
.status-tag--red    { background: var(--tag-red-bg); color: var(--tag-red-fg); }
.status-tag--blue   { background: var(--tag-blue-bg); color: var(--tag-blue-fg); }
.status-tag--gray   { background: var(--tag-gray-bg); color: var(--tag-gray-fg); }
~~~

浅色变量为默认主题；根节点设置 data-theme="dark" 时启用深色变量。上线前应在目标字体和显示环境中检测 WCAG 对比度；本交付未执行自动对比度测量。

### 五个使用示例与边界用例

| 输入 | 预期结果 |
|---|---|
| 任务：[绿:已完成] | 显示绿色“已完成”标签 |
| 审核：[黄:待处理]；发布：[红:阻塞] | 显示黄色和红色标签 |
| 说明：[蓝:请查看文档]；旧项：[灰:已归档] | 显示蓝色和灰色标签 |
| [绿:这段文字超过二十个字符的标签内容] | 超过 20 个码点，作为普通文本 |
| [绿:外层[红:内层]] [绿:] [紫:未知] [绿:<img src=x onerror=alert(1)>] | 嵌套、空文字、未知颜色不渲染；尖括号被转义，不执行 HTML |

补充：字符长度按 Unicode 码点计算，不按 UTF-16 code unit；组合字符/视觉字素簇如何计数未提及。含方括号的嵌套候选采取保守策略，不渲染。未知颜色保持普通文本。

## 交付二：热词结构化 JSON 格式

### 字段定义

采用“规范化词条 + 多平台观测”结构，跨平台相同词条合并，同时保留各平台热度与排名。

| 字段 | 类型 | 必填 | 说明 |
|---|---|---:|---|
| id | string | 是 | 稳定标识；生成策略未提及 |
| word | string | 是 | 原始展示词条 |
| normalized_word | string | 是 | 去重用规范化词 |
| category | string | 是 | 分类；枚举未提及 |
| status | string | 是 | new/rising/falling/archived |
| first_seen_at | date-time string | 是 | 首次发现时间 |
| last_fetched_at | date-time string | 是 | 最近抓取时间 |
| platforms | array | 是 | 至少一条平台观测 |
| platforms[].platform | enum string | 是 | wechat/weibo/douyin/xiaohongshu/x |
| platforms[].heat_value | number/null | 否 | 原始热度；无数据为 null |
| platforms[].rank | integer/null | 否 | 正整数排名；无数据为 null |
| platforms[].fetched_at | date-time string | 是 | 平台观测抓取时间 |
| platforms[].source_url | URI string/null | 否 | 来源链接；无数据为 null |

### JSON Schema（Draft 2020-12）

~~~json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "HotwordCollection",
  "type": "object",
  "additionalProperties": false,
  "required": ["items"],
  "properties": {
    "items": {
      "type": "array",
      "items": { "$ref": "#/$defs/hotword" }
    }
  },
  "$defs": {
    "platformObservation": {
      "type": "object",
      "additionalProperties": false,
      "required": ["platform", "fetched_at"],
      "properties": {
        "platform": {
          "type": "string",
          "enum": ["wechat", "weibo", "douyin", "xiaohongshu", "x"]
        },
        "heat_value": { "type": ["number", "null"], "minimum": 0 },
        "rank": { "type": ["integer", "null"], "minimum": 1 },
        "fetched_at": { "type": "string", "format": "date-time" },
        "source_url": { "type": ["string", "null"], "format": "uri" }
      }
    },
    "hotword": {
      "type": "object",
      "additionalProperties": false,
      "required": [
        "id", "word", "normalized_word", "category", "status",
        "first_seen_at", "last_fetched_at", "platforms"
      ],
      "properties": {
        "id": { "type": "string", "minLength": 1 },
        "word": { "type": "string", "minLength": 1 },
        "normalized_word": { "type": "string", "minLength": 1 },
        "category": { "type": "string", "minLength": 1 },
        "status": {
          "type": "string",
          "enum": ["new", "rising", "falling", "archived"]
        },
        "first_seen_at": { "type": "string", "format": "date-time" },
        "last_fetched_at": { "type": "string", "format": "date-time" },
        "platforms": {
          "type": "array",
          "minItems": 1,
          "items": { "$ref": "#/$defs/platformObservation" }
        }
      }
    }
  }
}
~~~

注：format 的实际校验取决于 JSON Schema 校验器是否启用 format 校验。热度值允许 null；各平台热度口径不同，不应直接横向比较。

### 去重、过期清理、异常处理

**跨平台去重**
1. 对词条做 Unicode NFC 规范化、去除首尾空白；可配置连续空白折叠。不要默认删除标点或自动合并同义词。
2. 以 normalized_word 为候选去重键；同词跨平台出现时合并到同一条记录的 platforms 数组，保留每个平台独立观测。
3. 同一平台同一词条多次抓取时，以最新有效观测作为当前值；历史快照是否另存未提及。
4. 语义相近但文本不同的词条不自动合并。

**过期清理**
- archived 可在面板默认隐藏，但保留记录。
- 连续缺失阈值、归档保留天数和物理删除周期均未提及，应由团队配置，不在此虚构天数。
- 单次抓取失败不等于词条过期；保留最后成功抓取时间和观测。

**异常数据**
- 平台未提供热度/排名时写 null，不用 0 伪造。
- 热度为负数、排名小于 1、时间格式错误或 URL 非法：隔离该观测并记录错误，不覆盖最近有效值。
- 词条为空、平台不在枚举内或必填字段缺失：拒绝该条并记录原因。
- 同一规范化词、同一平台、同一抓取时间的重复观测应去重。
- 区分抓取失败与成功但没有热词；失败不生成空词条。

### 三条示例 JSON

以下均为演示数据，不代表真实平台热榜。

~~~json
{
  "items": [
    {
      "id": "demo-001",
      "word": "城市徒步",
      "normalized_word": "城市徒步",
      "category": "生活方式",
      "status": "new",
      "first_seen_at": "2026-12-14T05:50:00+08:00",
      "last_fetched_at": "2026-12-14T06:00:00+08:00",
      "platforms": [
        {
          "platform": "weibo",
          "heat_value": 125000,
          "rank": 8,
          "fetched_at": "2026-12-14T06:00:00+08:00",
          "source_url": "https://example.com/demo/weibo-001"
        },
        {
          "platform": "x",
          "heat_value": null,
          "rank": 14,
          "fetched_at": "2026-12-14T05:58:00+08:00",
          "source_url": "https://example.com/demo/x-001"
        }
      ]
    },
    {
      "id": "demo-002",
      "word": "低碳出行",
      "normalized_word": "低碳出行",
      "category": "社会",
      "status": "rising",
      "first_seen_at": "2026-12-13T20:00:00+08:00",
      "last_fetched_at": "2026-12-14T06:00:00+08:00",
      "platforms": [
        {
          "platform": "douyin",
          "heat_value": 88000,
          "rank": 5,
          "fetched_at": "2026-12-14T06:00:00+08:00",
          "source_url": "https://example.com/demo/douyin-002"
        }
      ]
    },
    {
      "id": "demo-003",
      "word": "周末阅读",
      "normalized_word": "周末阅读",
      "category": "文化",
      "status": "archived",
      "first_seen_at": "2026-12-01T09:00:00+08:00",
      "last_fetched_at": "2026-12-10T09:00:00+08:00",
      "platforms": [
        {
          "platform": "xiaohongshu",
          "heat_value": null,
          "rank": null,
          "fetched_at": "2026-12-10T09:00:00+08:00",
          "source_url": null
        },
        {
          "platform": "wechat",
          "heat_value": 3200,
          "rank": 31,
          "fetched_at": "2026-12-09T09:00:00+08:00",
          "source_url": "https://example.com/demo/wechat-003"
        }
      ]
    }
  ]
}
~~~

## 未提及 / 待团队确定

- 分类正式枚举及维护责任人：未提及。
- id 正式生成策略：未提及。
- 上升/下降的比较窗口、阈值和基准：未提及；本交付只定义状态枚举，不擅自制定算法。
- 连续缺失阈值、归档保留天数和物理删除策略：未提及。
- 各平台热度字段单位、口径及可比性：未提及。
