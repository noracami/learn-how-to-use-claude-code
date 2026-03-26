# Pattern Extract — 設計文件

## 概述

透過 Skill + Hook 的組合，在對話中階段性回顧與整理學習筆記。
筆記是**給人看的**，用於事後翻閱、查詢、建立知識脈絡。

## 組成

| 元件 | 類型 | 職責 |
|------|------|------|
| `/review` | Skill | 引導式回顧對話，產出筆記 |
| Stop hook | Hook | 偵測長對話，提醒使用者回顧 |

## Skill `/review` 流程

```
使用者觸發 /review
  │
  ├─ 1. 掃描 ~/.claude/notes/ 下既有筆記，收集所有標籤
  │
  ├─ 2. 分析當前對話，列出觀察到的重點
  │     → 呈現給使用者，問：有沒有要補充或修正？
  │
  ├─ 3. 使用者回饋後，整理最終重點
  │
  ├─ 4. 標籤選取
  │     → 優先從既有標籤中選取
  │     → 不夠的話建議新標籤
  │     → 呈現給使用者確認
  │
  ├─ 5. 產出筆記（markdown + YAML frontmatter）
  │
  ├─ 6. 掃既有筆記，根據標籤找關聯
  │     → 附在 frontmatter 的 related 欄位
  │
  └─ 7. 存檔到 ~/.claude/notes/<YYYY-MM-DD>-<topic>.md
```

### 互動方式

引導式對話：Claude 先列出觀察，使用者補充修正，再產出筆記。
不是自動產出，也不是純問答。

### 階段性回顧

- 不需要等對話結束才回顧
- 每完成一個主題階段就可以觸發
- 同一次對話可以多次 /review，筆記各自獨立

## Stop Hook 提醒機制

### 觸發條件

- 事件：Stop（Claude 回應完畢）
- 對話輪數 >= 門檻值（預設 15 輪）
- 該 session 尚未提醒過

### 行為

透過 stdout 輸出一句提醒，注入 Claude 上下文：

```
這次對話已有 N 輪交流，可以用 /review 做階段性回顧
```

Claude 下次回應時會看到這個提醒並轉達給使用者。

### 防重複

用暫存檔記錄已提醒的 session_id，避免每次 Stop 都提醒。

## 筆記格式

```markdown
---
title: Hooks 研究 — SessionStart 機制
date: 2026-03-13
tags: [hooks, session-init, claude-code]
related: [2026-03-10-claude-code-intro.md]
---

## 重點摘要

- ...

## 踩坑紀錄

- ...

## 開放問題

- ...
```

### 欄位說明

| 欄位 | 說明 |
|------|------|
| `title` | 筆記標題，由 Claude 建議、使用者確認 |
| `date` | 回顧日期 |
| `tags` | 標籤陣列，優先使用既有標籤 |
| `related` | 關聯筆記的檔名陣列，透過標籤比對找出 |

### 內文區塊

依實際內容彈性調整，不強制每個區塊都要有內容：

- **重點摘要** — 這次學到什麼
- **踩坑紀錄** — 遇到什麼問題、怎麼解決
- **開放問題** — 還沒解決或值得後續探索的事

## 筆記存放

- 路徑：`~/.claude/notes/`
- 檔名：`YYYY-MM-DD-<topic>.md`
- topic 由 Claude 從筆記內容產生簡短的英文 slug
- 同一天多筆：各自獨立檔案（`-hooks-session-init`、`-hooks-pattern-extract`）

## 標籤管理

- 標籤儲存在各筆記的 frontmatter 中，無獨立的標籤清單檔
- 查詢時掃描所有筆記的 frontmatter 收集標籤
- 新建標籤時 Claude 建議、使用者確認
- 標籤可隨時手動更新（直接編輯筆記的 frontmatter）

## 關聯筆記

- 產出筆記時掃描 `~/.claude/notes/` 下所有筆記
- 比對標籤重疊度，找出相關筆記
- 前期筆記少，Claude 直接讀取所有筆記即可
- 未來筆記量大時再考慮索引或 RAG 機制
