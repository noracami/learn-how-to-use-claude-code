# Hooks 研究筆記

研究 Claude Code hooks 機制，以 ECC (everything-claude-code) 專案為參考。

## 研究對象

| Hook | 目錄 | 說明 |
|------|------|------|
| Session 初始化 | `session-init/` | 對話開始時偵測環境、載入前次上下文 |
| 模式萃取 | `pattern-extract/` | 對話結束時分析對話，萃取可重用模式 |

## 參考來源

- [everything-claude-code](https://github.com/affaan-m/everything-claude-code)
- hooks 定義檔：`hooks/hooks.json`
- 對應腳本：`scripts/hooks/session-start.js`、`scripts/hooks/evaluate-session.js`
- 持續學習設定：`skills/continuous-learning/`
