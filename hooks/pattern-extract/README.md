# Pattern Extract Hook 研究筆記

## 概述

Stop hook，在 Claude 每次回應完畢時背景觸發，用於萃取可重用模式。

## 功能

1. 從 stdin 取得 transcript_path
2. 讀取對話記錄
3. 計算使用者訊息數量
4. 訊息數 >= 10 才進行萃取（可設定門檻）
5. 萃取的模式存到 `~/.claude/skills/learned/`

## 設定參數（config.json）

- `min_session_length`: 最少訊息數門檻（預設 10）
- `extraction_threshold`: 萃取敏感度（medium）
- `auto_approve`: 是否自動核准（預設 false）
- `learned_skills_path`: 儲存路徑

## 可偵測的模式類型

- 錯誤解決流程
- 使用者修正建議
- 框架 workaround
- 除錯方法論
- 專案特定慣例

## 排除項目

- 簡單拼字錯誤
- 一次性修復
- 外部 API 問題

## 已知限制

ECC v1 的實作中，evaluate-session.sh 只是「標記」該做萃取，
並沒有自動將模式寫成 skill 檔案的完整邏輯。
萃取到應用的最後一哩路尚未完全接上。

## 決策

ECC 的 evaluate-session 只做了守門員（判斷門檻），沒有實際萃取。
我們決定改用 **Skill + Hook** 的組合方案：

- **Skill `/review`**：引導式回顧，產出給人看的 markdown 筆記
- **Stop hook**：偵測長對話，提醒使用者觸發 /review

設計文件：[`docs/specs/2026-03-13-pattern-extract-design.md`](../../docs/specs/2026-03-13-pattern-extract-design.md)
