# learn-how-to-use-claude-code

這個專案記錄學習 Claude Code 的過程，包含 hook 範例、設計文件、對話紀錄等。

## 對話紀錄

每次與 Claude Code 的對話結束前，將摘要寫入 `logs/yyyy-mm/dd.md`。

格式規範：

- 檔案路徑：`logs/{yyyy-mm}/{dd}.md`
- 同一天多次對話，用 `## HH:MM — 標題` 分隔
- 每段包含：
  - **想做什麼** — 目標
  - **嘗試過的方法** — 過程與失敗原因
  - **最終方案** — 採用的做法
  - **學到的事** — 值得記住的發現
