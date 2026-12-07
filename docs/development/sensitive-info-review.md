# 機微情報レビュー

このリポジトリは**テンプレート**で、コミットした内容は下流のすべてのクローンへ広がる。そのため「公開してよい」の基準は一般的なアプリケーションリポジトリより厳しい。公開前に追跡対象ファイル（主に `claude-home/`、`.devcontainer/`、ルートの `*.md`）をレビューする。

汎用の検査（カテゴリ・grep パターン・トリアージ・是正）は `publish-gate` スキル（`claude-home/skills/publish-gate/`）が担う。このドキュメントには、**この**テンプレートの公開に固有のこと（除外パス、事前確認済みの許可リスト、ここで漏洩が起きやすい場所）だけを記録する。

## `.gitignore` で除外されるもの

検査不要: `.env*`、`*.key`、`*.pem`、`CLAUDE.local.md`、個人用の egress 許可リスト（`allowed-domains.local.acl`）、`.DS_Store`、`.idea/`、`.vscode/`、`.local/`、`.devcontainer/ssh/*`（ログインを許可する SSH 公開鍵。追跡するのは `.gitkeep` だけ）、`claude-home/` の実行時状態（Claude Code の認証情報と履歴。無視するパスは個別に列挙し、テンプレートの資産は追跡したままにする）。カバー範囲は `git check-ignore <path>` で確認する。

## 事前確認済みの公開参照

リポジトリの既知の安全な参照は `.claude/publish-allowlist.txt` にある。これは `publish-gate` のチェックリストと `claude-home/hooks/check-sensitive-info.sh` が読むプロジェクトの許可リストで、指摘するのはこのファイルに載っていない出現だけにする。このファイルのほかに許可するもの:

- `.devcontainer/gateway/acl/allowed-domains.acl` の全エントリ。公開されたベンダー・レジストリ・ドキュメントのドメインで、egress 許可リストに追加した時点で確認済み
- `claude-home/rules/writing-style.instructions.md` の規定値（プレースホルダー）
- URL 以外に現れるハンドル `raiich` と、ユーザー `vscode`。それぞれこのリポジトリのオーナーと devcontainer のアカウント。素のパターンだとそれを含む実在のアドレスまで隠してしまうため、ファイルには載せない

## 漏洩が起きやすい場所

- `*.agent.md` / `SKILL.md` の例。セキュリティ概念の例が実在の値を使うようにずれやすく、具体的なパスに作者のマシン固有の配置が入り込むことがある
- `.devcontainer/devcontainer.json` / `docker-compose.yml`。compose プロジェクトの `name` やマウントパスにメンテナーの既定値が入りがち
- ログ出力やトランスクリプトを引用する新しい `docs/development/*.md`。ローカルパスが埋め込まれやすい

検査で新しい公開参照（新たに追加した公式ドキュメントのドメインなど）が見つかったら、以後のレビューで飛ばせるよう `.claude/publish-allowlist.txt` に追加する。
