---
name: suggestions
description: 蓄積した記録を一覧して見直し、同じ問題が報告閾値に達しているかを確かめる。ユーザーが「改善案を見せて」「suggestions を確認」などと求めたときに使う
---

# 記録の見直し

record-suggestion スキルが発生ごとに追記した記録をまとめ、ユーザーの判断に従って整理する。

## 出力先

蓄積ディレクトリーは `printf '%s\n' "${SUGGESTION_BOX_DIR:-$HOME/.local/share/suggestion-box}"` で解決する。記録は月ごとに `YYYY-MM.md` に、解決した問題は `resolved.md` に 1 問題 1 件で追記されている。

## テンプレート

- `${CLAUDE_SKILL_DIR}/references/resolved.md`

## 規則

- 報告閾値は環境変数 `SUGGESTION_BOX_THRESHOLD` を読み、未設定なら 3 とする
- 題名が違っても原因が同じなら同じ問題とみなす
- 同じ `session` の記録は 1 件と数える
- `resolved.md` の `records` にある ID の記録は外す
- 提案は記録の問題と回避策から考える
- 既存の記録は変更しない
- Issue 化などはユーザーが実行する

## 手順

1. 蓄積ディレクトリーの全ファイルを読む
    - ユーザーが期間を指定したらその月のファイルと `resolved.md` だけ読む
    - ファイルがなければ蓄積がないことを伝えて終了する
2. 同じ問題と判断した記録をまとめる
3. 次の問題を題名、件数、提案とともに先に挙げる
    - 件数が報告閾値に達した問題
    - `resolved.md` にある問題と同じで、`records` にない ID の記録がある問題
        - 再発として挙げる
4. `category` ごとに件数降順で、題名、ID、件数、最終日付、`repo` を表にして見せる
    - ID は同じ問題のものを列挙する
5. ユーザーが解決したと言った問題を、テンプレートに従って `resolved.md` の末尾に追記する
    - `records` に解決した記録の ID を書く
    - ファイルがなければ作る
