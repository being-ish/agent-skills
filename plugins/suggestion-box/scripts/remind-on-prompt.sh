#!/bin/sh
# UserPromptSubmit 時に、気づいた問題をその場で記録するよう main-agent に促す
# turn を増やさないため block せず additionalContext に 1 行足すだけにする
set -u

input=$(cat)

if ! command -v jq >/dev/null 2>&1; then
  exit 0
fi

# テストや個人の好みで差し替えられるよう環境変数を優先する
# .claude 配下は Claude Code の protected path で permissions.allow でも書き込みの承認を省けないため、既定を .local/share に置く
SUGGESTION_BOX_DIR="${SUGGESTION_BOX_DIR:-$HOME/.local/share/suggestion-box}"
# 記録のたびに読む量を抑えるため月ごとにファイルを分ける
SUGGESTION_BOX_CURRENT_FILE="$SUGGESTION_BOX_DIR/$(date '+%Y-%m').md"

session_id=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null)

context="作業中にツール、環境、スキル、指示、ドキュメント、手順など仕組み側の報告すべき問題や改善案に気づいたら、その場で suggestion-box:record-suggestion スキルで記録する。蓄積ディレクトリーは ${SUGGESTION_BOX_DIR}、当月ファイルは ${SUGGESTION_BOX_CURRENT_FILE}、session_id は ${session_id}"

jq -n --arg ctx "$context" '{
  hookSpecificOutput: {
    hookEventName: "UserPromptSubmit",
    additionalContext: $ctx
  }
}'
