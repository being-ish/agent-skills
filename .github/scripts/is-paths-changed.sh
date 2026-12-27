#!/bin/sh
# PR の変更ファイルに PATHS (on.paths と同じ glob、1 行 1 パターン) に一致するパスがあるかを GITHUB_OUTPUT の changed に出す
# pull_request 以外のイベントでは常に changed=true とする
# 環境変数: PATHS、PR (PR 番号)、GH_TOKEN、GH_REPO
# 失敗時は落ちるので、呼び出し側は changed != 'false' を「検査を実行する」として扱う
set -eu

if [ "${GITHUB_EVENT_NAME:-}" != pull_request ]; then
  echo "changed=true" >> "$GITHUB_OUTPUT"
  echo "Not a pull request, treating as changed"
  exit 0
fi

patterns=$(mktemp)
trap 'rm -f "$patterns"' EXIT

# glob を ERE に変換する
# 1. 正規表現のメタ文字をエスケープする
# 2. * を [^/]* にし、連続した ** 由来の [^/]*[^/]* を .* にする
# 3. ? を [^/] にする
# 4. 先頭の **/ と途中の /**/ はディレクトリーなしにも一致させる
# 5. 行全体に一致させる
printf '%s\n' "$PATHS" | grep -v '^[[:space:]]*$' | sed \
  -e 's/[].+()[{}^$|\\]/\\&/g' \
  -e 's/\*/[^\/]*/g' \
  -e 's/\[^\/\]\*\[^\/\]\*/.*/g' \
  -e 's/?/[^\/]/g' \
  -e 's/^\.\*\//(.*\/)?/' \
  -e 's/\/\.\*\//\/(.*\/)?/g' \
  -e 's/^/^/' \
  -e 's/$/$/' \
  > "$patterns"

if [ ! -s "$patterns" ]; then
  echo "::error::PATHS is empty"
  exit 1
fi

if ! files=$(gh api "repos/$GH_REPO/pulls/$PR/files" --paginate --jq '.[] | .filename, (.previous_filename // empty)'); then
  echo "::error::Could not list the changed files of PR #$PR"
  exit 1
fi

if printf '%s\n' "$files" | grep -qE -f "$patterns"; then
  echo "changed=true" >> "$GITHUB_OUTPUT"
  echo "Some of the given paths changed"
else
  echo "changed=false" >> "$GITHUB_OUTPUT"
  echo "None of the given paths changed"
fi
