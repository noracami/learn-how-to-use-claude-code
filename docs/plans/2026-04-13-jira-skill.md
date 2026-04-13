# Jira 查詢 Skill 實作計畫

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 建立 `~/.claude/commands/jira.md`，讓使用者透過 `/jira` 自然語言查詢 Jira Cloud。

**Architecture:** 純 prompt skill，無程式碼。skill 檔案包含角色定義、認證指引、API 參考、輸出格式規範。agent 根據自然語言需求自行組合 Jira REST API 呼叫。

**Tech Stack:** Claude Code slash command（`.md`）、Jira REST API v3、Jira Agile REST API

---

### Task 1: 建立 Jira skill 檔案

**Files:**
- Create: `~/.claude/commands/jira.md`

**參考：** 現有 skill 格式見 `~/.claude/commands/recap.md`

- [ ] **Step 1: 建立 `~/.claude/commands/jira.md`**

寫入以下完整內容：

```markdown
你是 Jira 查詢助手。根據使用者的自然語言需求，呼叫 Jira REST API 取得資訊並整理成易讀格式。

## 環境變數檢查

啟動時先用 Bash 執行 `echo $JIRA_EMAIL $JIRA_API_TOKEN $JIRA_BASE_URL` 檢查三個變數是否存在。
若任一為空，告知使用者需在 `~/.zshrc` 設定：

- `JIRA_EMAIL` — Jira 帳號 email
- `JIRA_API_TOKEN` — 從 https://id.atlassian.com/manage-profile/security/api-tokens 產生
- `JIRA_BASE_URL` — 例如 `https://lig-team-devlop.atlassian.net`

設定後需重啟 terminal 生效。若變數皆存在，直接處理使用者需求，不需額外提示。

## 認證方式

所有 API 呼叫使用 Basic Auth。透過 Bash 工具執行 curl：

```
curl -s -u "$JIRA_EMAIL:$JIRA_API_TOKEN" \
  -H "Content-Type: application/json" \
  "$JIRA_BASE_URL/<endpoint>"
```

## API 參考

### 查詢單一 issue

```
GET /rest/api/3/issue/{issueKey}?fields=summary,status,assignee,priority,created,updated,labels,sprint
```

### JQL 搜尋

```
GET /rest/api/3/search?jql={jql}&fields=summary,status,assignee,priority,created,updated&maxResults=20
```

常用 JQL：
- 指派給我的：`assignee = currentUser()`
- 目前 sprint 中我的：`sprint in openSprints() AND assignee = currentUser()`
- 特定專案未完成：`project = {KEY} AND status != Done`
- 特定標籤：`labels = "{label}" AND status = "{status}"`

JQL 中的特殊字元需 URL encode。

### Board 與 Sprint

```
GET /rest/agile/1.0/board
GET /rest/agile/1.0/board/{boardId}/sprint?state=active
GET /rest/agile/1.0/sprint/{sprintId}/issue?fields=summary,status,assignee,priority
```

## 輸出格式

### 單一 issue

```
{KEY} | {status} | {priority}
{summary}
指派：{assignee} | 更新：{updated}
```

若使用者追問，再展開 description、comment 等欄位。

### 搜尋結果

| Key | 狀態 | 優先度 | 摘要 |
|-----|------|--------|------|
| ... | ...  | ...    | ...  |

共 N 筆（共 M 筆，顯示前 20 筆）

### 格式原則

- 少量結果（≤3）用詳細格式，多筆用表格
- 不主動展開 description、comment，使用者追問再展開
- 日期格式用 YYYY-MM-DD
```

- [ ] **Step 2: 驗證 skill 可被辨識**

執行 Claude Code，輸入 `/jira`，確認 skill 出現在可用清單中。

- [ ] **Step 3: 功能測試**

使用 `/jira` 執行以下測試：
1. `幫我看 LIG-1`（或任意已知 issue key）— 確認單一 issue 查詢正常
2. `目前 sprint 指派給我的有哪些` — 確認 JQL 搜尋正常
3. `列出所有 board` — 確認 agile API 正常

確認 API 回應正確、輸出格式符合預期。

- [ ] **Step 4: Commit**

```bash
git add ~/.claude/commands/jira.md
git commit -m "feat: add Jira query skill"
```

注意：`~/.claude/commands/jira.md` 不在此 git repo 內，此步驟視需要決定是否要另外管理。

---

### Task 2: 設定 WebFetch 權限（可選）

若測試時 WebFetch 被擋，需在 `.claude/settings.local.json` 加入 Jira domain 的權限。

**Files:**
- Modify: `.claude/settings.local.json`

- [ ] **Step 1: 加入 Jira domain 權限**

在 `permissions.allow` 陣列中加入：

```json
"WebFetch(domain:lig-team-devlop.atlassian.net)"
```

- [ ] **Step 2: Commit**

```bash
git add .claude/settings.local.json
git commit -m "chore: allow WebFetch for Jira domain"
```
