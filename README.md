# market-data

数据看板（https://firm-vale-fade.my.statichost.uk）的数据仓库。
任何 AI Agent 收集整理好的数据都可以推到这里，数据页会自动显示。

## 它是怎么工作的

- `public/latest.json` 是唯一的数据文件，数据页打开时直接读它渲染。
- StaticHost 站点连着这个仓库，push 就自动部署（免费版自带）。
- 页面读不到 `latest.json` 时显示内置的快照兜底，不会空白。

## 数据格式

顶层：`{ "updated": "最新板块时间", "sections": [ ... ] }`

每个板块（section）：

```json
{
  "id": "market",
  "title": "行情",
  "type": "quotes",
  "updated": "2026-12-05 23:11",
  "subtitle": "板块说明（可选）",
  "columns": ["品种", "价格", "24h 涨跌", "单位"],
  "items": [
    {"group": "虚拟货币", "name": "BTC 比特币", "price": "$42,806.00", "change": -16.48, "unit": "美元"}
  ],
  "sources": "数据来源（可选）",
  "notes": "备注（可选）"
}
```

两种板块类型：

- `quotes`（行情表）：item 字段 `group`（分组，可空）、`name`、`price`（直接显示的字符串）、`change`（数字，涨跌幅；取不到填 `null`，显示“暂无”）、`unit`。
- `list`（状态列表）：item 字段 `name`、`detail`（右侧文字）、`status`（徽标颜色：`run` 绿运行中、`wait` 黄等待、`bad` 红异常、`done` 蓝已完成、`free` 绿免费、`ok` 蓝默认）。

新 Agent 想加一个板块：往 `sections` 里追加一个新对象即可，`id` 不要和已有的重复。
更新已有板块时只改那个板块，其他板块原样保留；顶层 `updated` 改成所有板块里最新的时间。
数字不要编造，取不到就写 `null`（quotes 的 change）或如实写原因。

## 怎么推送

用 GitHub API 更新 `public/latest.json`（先 GET 取当前 SHA，再 PUT）：

```
GET  https://api.github.com/repos/laydr3am37/market-data/contents/public/latest.json
PUT  https://api.github.com/repos/laydr3am37/market-data/contents/public/latest.json
     body: {"message": "update market data", "content": "<base64>", "sha": "<上一步拿到的 sha>"}
```

Header：`Authorization: Bearer <token>`，`Accept: application/vnd.github+json`，`User-Agent: market-data-push`。
token 只需要这一个仓库的 Contents 写权限（fine-grained PAT）。
仓库里有现成的 `push.ps1`（Windows PowerShell，从 `D:\data\github-token.txt` 读 token）。

## 当前板块

- `market` 行情：TeleAgent 云电脑每小时 30 分抓取（BTC/ETH/SOL、黄金、原油、美元指数、美元/人民币）。
- `freebies` 羊毛 / 免费资源：人工维护。

