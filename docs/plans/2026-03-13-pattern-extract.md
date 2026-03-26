# Pattern Extract 實作計畫

**Goal:** 建立 `/review` skill + Stop hook 提醒機制，用引導式回顧產出學習筆記

**Architecture:** Skill 定義引導式回顧流程，Stop hook 用 bash 計算對話輪數並提醒。筆記以 markdown + YAML frontmatter 存放在 `~/.claude/notes/`。

**Spec:** [`docs/specs/2026-03-13-pattern-extract-design.md`](../specs/2026-03-13-pattern-extract-design.md)

---

## 檔案結構

| 檔案 | 動作 | 職責 |
|------|------|------|
| `hooks/pattern-extract/review-reminder.sh` | 建立 | Stop hook 腳本，計算輪數、提醒回顧 |
| `hooks/pattern-extract/hook-config.json` | 建立 | hook 設定片段 |
| `.claude/settings.local.json` | 修改 | 掛載 Stop hook |
| `.claude/commands/review.md` | 建立 | `/review` slash command 定義 |

---

## Task 1: 建立筆記目錄

- [ ] **Step 1:** 建立 `~/.claude/notes/` 目錄

```bash
mkdir -p ~/.claude/notes
```

- [ ] **Step 2:** 驗證目錄存在

```bash
ls -la ~/.claude/notes/
```

---

## Task 2: 建立 Stop hook 提醒腳本

**Files:**
- Create: `hooks/pattern-extract/review-reminder.sh`
- Create: `hooks/pattern-extract/hook-config.json`

- [ ] **Step 1:** 建立 `review-reminder.sh`

腳本邏輯：
1. 從 stdin 讀取 JSON，取得 `session_id` 和 `transcript_path`
2. 檢查暫存檔 `/tmp/claude-review-reminded-<session_id>` 是否存在（防重複）
3. 用 grep 計算 transcript 中 user 訊息數
4. >= 15 則：stdout 輸出提醒文字，建立暫存檔
5. < 15 則：靜默退出

- [ ] **Step 2:** 建立 `hook-config.json`

Stop event，matcher `*`，timeout 5 秒。

- [ ] **Step 3:** 測試腳本

用假的 transcript 檔案測試兩個路徑：
- 訊息數不足 → 無輸出
- 訊息數足夠 → 有提醒
- 再跑一次 → 無提醒（防重複）

---

## Task 3: 掛載 Stop hook

**Files:**
- Modify: `.claude/settings.local.json`

- [ ] **Step 1:** 在 settings.local.json 的 hooks 區段加入 Stop hook 設定

- [ ] **Step 2:** 驗證 JSON 格式正確

```bash
jq . .claude/settings.local.json
```

---

## Task 4: 建立 `/review` slash command

**Files:**
- Create: `.claude/commands/review.md`

- [ ] **Step 1:** 建立 `.claude/commands/` 目錄

- [ ] **Step 2:** 撰寫 `review.md`

slash command 的 prompt 內容，引導 Claude 執行回顧流程：

1. 掃描 `~/.claude/notes/` 收集既有標籤
2. 分析當前對話，列出重點
3. 問使用者補充修正
4. 從既有標籤選取 + 建議新標籤，問使用者確認
5. 掃既有筆記找關聯（標籤重疊）
6. 產出 markdown + frontmatter 筆記
7. 存檔到 `~/.claude/notes/YYYY-MM-DD-<topic>.md`

- [ ] **Step 3:** 測試 — 在 Claude Code 中執行 `/review`，確認流程可走通

---

## 執行順序

Task 1 → Task 2 → Task 3 → Task 4

Task 1 是前置條件（目錄要先存在）。
Task 2、3 是 hook 部分。
Task 4 是 skill 部分，可獨立運作。
