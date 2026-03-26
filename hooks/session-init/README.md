# Session Init Hook 研究筆記

## 概述

SessionStart hook，在每次對話開始時觸發。

## 功能

1. 偵測專案的套件管理器（npm/yarn/pnpm/bun）
2. 辨識專案類型（語言、框架）
3. 載入前次 session 摘要（7 天內）
4. 掃描已學習的 skill 數量
5. 顯示可用的 session 別名（最多 5 個）

## 運作原理

- hook 的 stdout 會被注入為 Claude 的上下文
- 腳本把偵測到的資訊 print 出來，Claude 就能「看到」
- 錯誤處理採寬容策略，不中斷 session

## ECC 原始設定

事件：`SessionStart`，matcher：`*`

透過 `run-with-flags.js` 包裝執行 `session-start.js`，
支援 minimal/standard/strict 三種模式。

---

## ECC 原始碼分析

### run-with-flags.js — Hook 執行包裝器

職責：根據 hook profile 旗標決定是否執行目標腳本。

```
呼叫方式：node run-with-flags.js <hookId> <scriptPath> [profilesCsv]
```

**流程：**

1. 從 stdin 讀取 JSON（最多 1MB）
2. 檢查 `isHookEnabled(hookId, profiles)` — 未啟用就直接透傳 stdin 到 stdout
3. 解析 plugin root 路徑（`CLAUDE_PLUGIN_ROOT` 環境變數或相對推算）
4. 防止 path traversal 攻擊（`scriptPath` 必須在 plugin root 下）
5. 優先用 `require()` 直接載入（省 ~50-100ms），條件是腳本有 `module.exports.run`
6. 否則退回 `spawnSync` 開子行程執行（legacy path）

**設計重點：**

- 所有錯誤都不阻斷（exit 0），確保 hook 失敗不影響使用
- 有 30 秒 timeout 限制
- stdin 透傳機制：未啟用或出錯時，原封不動把 stdin 輸出到 stdout

### session-start.js — 主要邏輯

依賴四個內部模組：
- `../lib/utils` — 檔案操作、目錄管理、log/output 工具
- `../lib/package-manager` — 套件管理器偵測
- `../lib/session-aliases` — session 別名管理
- `../lib/project-detect` — 專案類型偵測

**流程：**

```
1. 取得 sessions 和 learned-skills 目錄，確保存在
2. 找最近 7 天的 *-session.tmp 檔案
3. 有的話讀取最新一個的內容
   → 如果不是空白範本，output() 到 stdout（注入 Claude 上下文）
4. 掃描 learned skills 目錄的 *.md 檔案，log 數量
5. 列出最多 5 個 session 別名，log 名稱
6. 偵測套件管理器
   → 有明確設定：log 名稱和來源
   → 沒有設定（source=default）：顯示選擇提示
7. 偵測專案類型（語言、框架）
   → 有偵測到：log + output JSON 到 stdout
```

**兩種輸出管道：**

| 函式 | 輸出到 | 用途 |
|------|--------|------|
| `log()` | stderr | 除錯用，使用者在 verbose 模式（Ctrl+O）才看得到 |
| `output()` | stdout | **注入 Claude 上下文**，Claude 會看到這些資訊 |

只有兩樣東西會注入 Claude 上下文：
1. 前次 session 摘要
2. 專案類型 JSON

### project-detect.js — 專案類型偵測

支援 12 種語言、25 個框架，兩種偵測策略並行：

**語言偵測：**
- marker 檔案（`package.json`、`go.mod` 等）
- 副檔名掃描（掃根目錄有無 `.py`、`.go`、`.rs` 等）
- 去重邏輯：同時偵測到 TypeScript 和 JavaScript 時移除 JavaScript

**框架偵測：**
- marker 檔案（`next.config.js`、`angular.json`、`artisan` 等）
- 解析 6 種依賴格式（package.json、requirements.txt、pyproject.toml、go.mod、Cargo.toml、composer.json、mix.exs）

**額外邏輯：**
- primary 判定：第一個框架 > 第一個語言 > unknown
- fullstack 判定：同時有前端框架和後端框架時標記為 fullstack

---

## 效益分析與決策

### 專案環境偵測的實際效益

| 資訊 | Claude 本來就會做的事 | hook 提供的增量價值 |
|------|----------------------|-------------------|
| 語言 | 你一問問題，Claude 就會去看檔案 | 低 — 省幾秒探索時間 |
| 框架 | 同上 | 低 |
| 套件管理器 | 通常猜 npm，偶爾猜錯 | 中 — 避免跑錯指令 |
| 具體依賴版本 | 需要時才去讀 | 幾乎沒有 — 太細 |

### Context 佔用

不管偵測邏輯多複雜，最終 stdout 輸出都是 ~20-50 tokens，與偵測邏輯複雜度無關。

### 副檔名掃描 vs 依賴解析

- **副檔名掃描**：幾行 bash，涵蓋「有 .py 檔但沒 requirements.txt」的情境，CP 值高
- **依賴解析**：用 bash 解析 TOML、go.mod 等格式很醜且難維護，改 Node.js 則腳本從 ~60 行膨脹到 ~200 行

### Session 摘要載入的限制

ECC 的 session-start.js 會載入前次 session 摘要（最近 7 天的 `*-session.tmp`），
但這需要**另一端配合** — 必須有其他 hook 在 session 結束時產生摘要並寫入檔案。
儲存端沒接好，讀取端就是空的。此問題與 pattern-extract 本質相同。

### 決策

- [x] 偵測套件管理器 — 已實作
- [x] 偵測專案語言/框架（marker 檔案） — 已實作
- [ ] 副檔名掃描 — 值得加，但優先度低
- [x] 依賴格式解析 — **不做**，bash 不適合且效益低
- [ ] 前次 session 載入 — 暫不做，需先解決儲存端（與 pattern-extract 一併規劃）
- [ ] Session 別名 — 暫不做
- [ ] Learned skills 掃描 — 配合 pattern-extract 再做

---

## 簡化版實作

目標：用一個 bash 腳本做到核心功能，不依賴外部模組，適合實驗和學習。

### 腳本

見 `session-init.sh`

### 掛載方式

見 `hook-config.json`，設定加到 `.claude/settings.local.json` 的 hooks 區段。

## 實驗紀錄

- 已掛載到本專案的 `.claude/settings.local.json`
- 本專案無 package.json 等標記檔案，預期不會輸出環境資訊（正常行為）
- 用 `test-fixtures/fake-project/` 測試，可正確偵測 pnpm + JS/TS/Python/Go + Next.js/React/Docker
