# Jira 查詢 Skill 設計

## 概述

建立一個 Claude Code skill（`/jira`），讓使用者透過自然語言查詢公司 Jira Cloud 上的 issue、sprint、board 等資訊。

## 方案

採用純 Skill prompt（方案 A）：skill 本身是一份 `.md` 指引，agent 根據自然語言需求自行組合 Jira REST API 呼叫。不寫 helper script，不建 MCP server。

選擇理由：
- 需求目前以查詢為主，API 呼叫不複雜
- 自然語言驅動需要彈性，寫死腳本反而受限
- 日後要擴充，只需更新 prompt 內容

## 環境變數

使用者在 `~/.zshrc` 設定：

```bash
export JIRA_EMAIL="your-email@company.com"
export JIRA_API_TOKEN="your-api-token"
export JIRA_BASE_URL="https://lig-team-devlop.atlassian.net"
```

Skill 啟動時先檢查三個變數是否存在，缺少就提醒使用者。

## 檔案位置

`~/.claude/commands/jira.md` — 跨專案通用。

## 認證方式

Jira Cloud Basic Auth：`email:api_token` 經 base64 編碼後放入 Authorization header。

透過 `WebFetch` 工具呼叫 API，header 帶：
```
Authorization: Basic <base64(JIRA_EMAIL:JIRA_API_TOKEN)>
Content-Type: application/json
```

## API Endpoint 參考

| 操作 | Endpoint | 說明 |
|------|----------|------|
| 查 issue 詳情 | `GET /rest/api/3/issue/{issueKey}` | 帶 `fields` 參數控制回傳欄位 |
| JQL 搜尋 | `GET /rest/api/3/search?jql={jql}` | 支援任意 JQL |
| 我的 issue | JQL: `assignee = currentUser()` | 指派給自己的 |
| Sprint 內容 | `GET /rest/agile/1.0/sprint/{sprintId}/issue` | 需先查 board → active sprint |
| Board 列表 | `GET /rest/agile/1.0/board` | 查所有 board |
| Active sprint | `GET /rest/agile/1.0/board/{boardId}/sprint?state=active` | 進行中的 sprint |

### JQL 組合範例

- 某 sprint 中指派給我的：`sprint in openSprints() AND assignee = currentUser()`
- 特定專案未完成的：`project = LIG AND status != Done`
- 特定標籤：`labels = "frontend" AND status = "In Progress"`

## 設計決策

- **預設只取必要欄位**：summary, status, assignee, priority, created, updated — 降低 token 消耗
- **搜尋結果預設 `maxResults=20`** — 避免一次拉太多
- **使用 `WebFetch`** 而非 `curl` — 與現有權限機制一致

## 輸出格式

### 單一 issue

```
LIG-123 | In Progress | High
前端登入頁面 RWD 調整
指派：kerke | 更新：2026-04-11
```

### 搜尋結果（清單）

```
| Key     | 狀態        | 優先度 | 摘要                     |
|---------|------------|--------|--------------------------|
| LIG-123 | In Progress | High   | 前端登入頁面 RWD 調整      |
| LIG-124 | To Do       | Medium | API rate limit 機制       |
| LIG-125 | Done        | Low    | 更新 README              |

共 3 筆（共 15 筆，顯示前 20 筆）
```

### 格式原則

- 根據筆數自動決定詳細或表格格式
- 不主動展開大量文字欄位（description、comment），使用者追問再展開
- 節省 token 為優先

## 未來擴充方向

目前僅支援查詢，日後可擴充：
- 建立 issue
- 更新狀態、指派
- 加 comment
- 從 git branch name 自動關聯 issue
