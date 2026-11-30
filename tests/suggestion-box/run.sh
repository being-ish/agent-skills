#!/bin/sh

# suggestion-box プラグインの hook スクリプトをテストする
# hook は sh スクリプトとして起動されるため、別プロセスの実行とファイル I/O を避けられず medium で書く

set -u

cd "$(dirname "$0")/../.." || exit 1

PROMPT_SCRIPT="plugins/suggestion-box/scripts/remind-on-prompt.sh"
RECORD_SKILL="suggestion-box:record-suggestion"

tmpdir=$(mktemp -d) || exit 1
trap 'rm -rf "$tmpdir"' EXIT

# hook が当月ファイル名を組む date を固定値を返すスタブに差し替え、月の切り替わりで結果が変わらないようにする
FIXED_MONTH="2026-01"
mkdir -p "$tmpdir/bin" "$tmpdir/nojq"
printf '#!/bin/sh\nprintf "%%s\\n" "%s"\n' "$FIXED_MONTH" > "$tmpdir/bin/date"
chmod +x "$tmpdir/bin/date"
# jq がない環境を作る
# PATH を差し替えると sh 自身の検索にも影響するため、hook が使うコマンドだけを置く
ln -s "$(command -v sh)" "$tmpdir/nojq/sh"
ln -s "$(command -v cat)" "$tmpdir/nojq/cat"
ln -s "$tmpdir/bin/date" "$tmpdir/nojq/date"

failures=0

# hook は失敗しても Claude Code を止めないよう常に 0 で終わる
assert_exit_ok() {
  desc="$1"
  actual="$2"
  if [ "$actual" -ne 0 ]; then
    echo "NG: $desc: exit code は 0 を期待したが $actual だった" >&2
    failures=$((failures + 1))
  else
    echo "OK: $desc"
  fi
}

assert_contains() {
  desc="$1"
  haystack="$2"
  needle="$3"
  case "$haystack" in
    *"$needle"*)
      echo "OK: $desc"
      ;;
    *)
      echo "NG: $desc: 出力に \"$needle\" が含まれない" >&2
      failures=$((failures + 1))
      ;;
  esac
}

assert_empty() {
  desc="$1"
  out="$2"
  if [ -n "$out" ]; then
    echo "NG: $desc: 出力が空でない: $out" >&2
    failures=$((failures + 1))
  else
    echo "OK: $desc"
  fi
}

# 環境変数は呼び出し側が関数に前置して渡す
# 呼び出しは $( ) の中で行うため、処理系が関数呼び出し後も代入を残しても親には漏れない
run_prompt() {
  printf '%s' "$1" | PATH="${PATH_OVERRIDE:-$tmpdir/bin:$PATH}" sh "$PROMPT_SCRIPT" 2>&1
}

input='{"session_id": "sess-1", "cwd": "/work/repo", "prompt": "hi"}'

# 蓄積ディレクトリーを環境変数で指定
out=$(SUGGESTION_BOX_DIR="$tmpdir/box" run_prompt "$input")
rc=$?
assert_exit_ok "env-dir: exit code は 0" "$rc"
assert_contains "env-dir: additionalContext を返す" "$out" '"additionalContext"'
assert_contains "env-dir: スキル名を含む" "$out" "$RECORD_SKILL"
assert_contains "env-dir: 指定した蓄積ディレクトリーを含む" "$out" "蓄積ディレクトリーは $tmpdir/box、"
assert_contains "env-dir: 当月ファイルを含む" "$out" "$tmpdir/box/$FIXED_MONTH.md"
assert_contains "env-dir: session_id を含む" "$out" "sess-1"

# 環境変数なし
out=$(SUGGESTION_BOX_DIR="" HOME="$tmpdir/home" run_prompt "$input")
assert_contains "default-dir: 既定の蓄積ディレクトリーの当月ファイルを含む" "$out" "$tmpdir/home/.local/share/suggestion-box/$FIXED_MONTH.md"

# 入力に session_id がない
out=$(run_prompt '{"cwd": "/work/repo"}')
rc=$?
assert_exit_ok "no-session: exit code は 0" "$rc"
assert_contains "no-session: session_id を空で返す" "$out" 'session_id は "'

# 入力が JSON でない
out=$(run_prompt 'not json')
rc=$?
assert_exit_ok "broken-input: exit code は 0" "$rc"
assert_contains "broken-input: additionalContext を返す" "$out" '"additionalContext"'

# jq がない
out=$(PATH_OVERRIDE="$tmpdir/nojq" run_prompt "$input")
rc=$?
assert_exit_ok "nojq: exit code は 0" "$rc"
assert_empty "nojq: 出力なし" "$out"

if [ "$failures" -gt 0 ]; then
  echo "テスト失敗: $failures 件" >&2
  exit 1
fi

echo "テスト成功"
