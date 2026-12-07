# Jumpstarter（このテンプレートリポジトリ自体の開発指示）

このテンプレートリポジトリ自体の開発ガイド。編集対象は `claude-home/` で、記述規約は
[docs/development/authoring-guide.md](docs/development/authoring-guide.md) にある。

## 言語

Markdown は日本語で書く。ただし `README.md` は英語で、日本語版は `README.ja.md`。シェルスクリプト・設定ファイルのコメントは英語。

## 規約

- `claude-home/rules/*.instructions.md` は、`claude-home/` 自体やルールファイルも含め、このリポジトリのすべてのファイルに適用する。
- `claude-home/` は dev container 内でユーザーレベルの `~/.claude` としてマウントされる。編集は実行中のセッションにすぐ反映される。
- 今回の編集を超えて適用すべき規約（frontmatter のルール、記述パターン、検証済みの落とし穴）がセッション中に見つかったら、後のセッションが導き直さずに済むよう authoring guide に追記する。
