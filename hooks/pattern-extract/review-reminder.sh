#!/bin/bash
# Review Reminder — Stop hook
# 偵測長對話，提醒使用者用 /recap 做階段性回顧
#
# 觸發時機：Stop（Claude 回應完畢）
# stdin: Claude 提供的 JSON（含 session_id, transcript_path）
# stdout: 提醒文字（注入 Claude 上下文）
# stderr: 除錯訊息

set -euo pipefail

THRESHOLD=15
INPUT=$(cat)

# 取得 session_id 和 transcript_path
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty' 2>/dev/null)
TRANSCRIPT_PATH=$(echo "$INPUT" | jq -r '.transcript_path // empty' 2>/dev/null)

# 缺少必要資訊就靜默退出
if [[ -z "$SESSION_ID" || -z "$TRANSCRIPT_PATH" || ! -f "$TRANSCRIPT_PATH" ]]; then
  exit 0
fi

# 防重複：檢查是否已提醒過
REMINDED_FLAG="/tmp/claude-review-reminded-${SESSION_ID}"
if [[ -f "$REMINDED_FLAG" ]]; then
  exit 0
fi

# 計算 user 訊息數
MSG_COUNT=$(grep -c '"type":"user"' "$TRANSCRIPT_PATH" 2>/dev/null || echo "0")

echo "[ReviewReminder] session=$SESSION_ID messages=$MSG_COUNT threshold=$THRESHOLD" >&2

if [[ "$MSG_COUNT" -ge "$THRESHOLD" ]]; then
  touch "$REMINDED_FLAG"
  echo "這次對話已有 ${MSG_COUNT} 輪交流，可以用 /recap 做階段性回顧。"
fi

exit 0
