# suggestion-box

エージェントが作業中に気づいた仕組み側の問題や改善案をリポジトリー横断の蓄積ディレクトリーに記録し、同じ問題が繰り返し出たら報告する。Thoughtworks Technology Radar の [agent suggestion box](https://www.thoughtworks.com/radar/techniques/agent-suggestion-box) を Claude Code 向けに実装した。

## インストール

```
/plugin marketplace add being-ish/agent-skills
/plugin install suggestion-box@being-ish
```

## 使い方

- エージェントが作業中に気づいた問題を `record-suggestion` スキルで記録する
- `/suggestion-box:suggestions` で一覧し、報告閾値に達した問題を先に挙げる
- 解決したと伝えると一覧から外れる

## 設定

環境変数で変えられる。`~/.claude/settings.json` の `env` に書く。パスは絶対パスで書く。

| 環境変数                   | 既定値                              | 内容               |
|----------------------------|-------------------------------------|--------------------|
| `SUGGESTION_BOX_DIR`       | `$HOME/.local/share/suggestion-box` | 蓄積ディレクトリー |
| `SUGGESTION_BOX_THRESHOLD` | `3`                                 | 報告閾値、同じ問題のセッション数で数える |

蓄積ディレクトリーへの書き込みの承認を省くには `permissions.allow` に加える。

```json
{
  "permissions": {
    "allow": ["Edit(~/.local/share/suggestion-box/**)"]
  }
}
```
