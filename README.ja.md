# Jumpstarter - Claude Code の設定テンプレート

[ [English](README.md) | **日本語** ]

## Jumpstarter とは

Claude Code の設定テンプレートリポジトリです。本来は整備にコストがかかる Rules / Skills / Hooks を同梱済みで、clone して使い始めるだけで開発そのものに集中できます。
Claude Code の利用で**ユーザーが頑張らない**ことを目指します:

- **長いプロンプト不要** — コードベース調査・要件のヒアリング・自己レビューを適切に実行する仕組みを用意しています。
- **凝った仕組みは後回し** — MCP やマルチエージェントに頼らず、Rules / Skills をメインに使います。
- **継続的改善も手軽** — 改善点やベストプラクティスにもとづき、設定を継続的に改善していけます。

さらに、エージェントを安全に自律実行するための **dev container** も同梱しています。外部通信を許可した宛先だけに制限し、Node / Python / Go / .NET などの言語ランタイムも揃えているため、隔離された環境ですぐに開発が始められます。

---

## 使い方

メインの使い方は同梱の dev container です。コンテナを使わず、`claude-home/` を `~/.claude` にリンクして使うこともできます。

### dev container で使う

**スコープ**とは、同じコンテナに見せてよいリポジトリ群（信頼レベル）の単位で、ホスト上の 1 つの親ディレクトリ（スコープディレクトリ）にまとめます。スコープ内の全リポジトリで 1 つのコンテナを共用します。

前提: Docker と、VS Code（Dev Containers 拡張）。ホスト側 VS Code のユーザー設定に次を追加してください。追加しないと、コンテナ内の git と Docker が VS Code 経由でホストの資格情報を使えてしまいます。

```jsonc
"dev.containers.gitCredentialHelperConfigLocation": "none",
"dev.containers.copyGitConfig": false,
"dev.containers.dockerCredentialHelper": false
```

ホストの SSH エージェント（`SSH_AUTH_SOCK`）は VS Code が転送したままなので、そこに読み込んだ鍵はコンテナから使えます。`ssh.github.com:443` 経由での GitHub へのアクセスも含みます。

jumpstarter を好きな場所に clone します。どのスコープからも同じチェックアウトを使うため、clone は 1 つで足ります。開発するリポジトリはスコープディレクトリ配下へ clone します（コンテナは GitHub の HTTPS 用資格情報を持たないため、clone はホスト側で行います）。

```bash
git clone https://github.com/raiich/jumpstarter.git
```

スコープディレクトリへ、コンテナ定義を `<スコープディレクトリ>/.devcontainer` として symlink します。

```bash
cd <スコープディレクトリ>
ln -s <jumpstarterのパス>/.devcontainer .devcontainer
```

スコープディレクトリを VS Code で開いて **Dev Containers: Reopen in Container** を実行し（初回はイメージのビルドに時間がかかります）、コンテナ内のターミナルで開発します:

```bash
cd /workspaces/<your-repo>
claude
```

初回の `claude` はログインを求めます。表示される URL をホストのブラウザで開いて認証し、コードを貼り付けます（Anthropic のドメインは egress 許可済みです）。

スコープディレクトリは `/workspaces` に読み書き可能でマウントされます。egress は制限されますが、ローカルファイルは制限されないため、secrets を含むリポジトリは別の親ディレクトリに置いてください。jumpstarter の checkout 自体も同様で、スコープ内に置くと `.devcontainer/` のポリシーファイル（egress の許可ドメイン・`ssh/` の鍵）がエージェントから書き換え可能になります。反映は次回の gateway 再起動時なので、再起動前に差分を確認してください。許可ドメインは `.devcontainer/gateway/acl/allowed-domains.acl` で調整でき、コミットしたくない個人用のドメインは、同じ場所に同形式の `allowed-domains.local.acl`（gitignore 済み）を作って足します。

チェックアウトの `claude-home/` は Claude Code の設定ディレクトリ（`CLAUDE_CONFIG_DIR`）としてマウントされます。リポジトリ側にファイルを足さなくても同梱の Rules / Skills / Hooks が全リポジトリで働き、実行時の rules / skills / settings の変更（`/kaizen` 等）はチェックアウトへの git diff としてレビューできます。認証・履歴も同じ場所に置かれ gitignore されるため、コンテナを作り直しても保持されますが、チェックアウトでの `git clean -xdf` では消えます。

#### スコープごとにコンテナを分ける

リポジトリ群や信頼レベルの異なるスコープは分けて使います。スコープディレクトリごとに `.devcontainer` symlink を作り、それぞれを別の VS Code ウィンドウで開きます。コンテナは compose プロジェクト名で区別され、その名前はスコープディレクトリごとにツールが決めます。そのため別ディレクトリを開けば別のコンテナが起動します。ディレクトリ名（basename）が同じスコープ同士は同じプロジェクトになる場合があるので、片方をリネームするか、CLI から起動する場合はスコープごとに `COMPOSE_PROJECT_NAME` を固定します（[direnv](https://direnv.net/) など）。

分かれるのはマウント範囲だけで、設定ディレクトリ（設定・認証・履歴）は全スコープ共通です。別スコープに同名ディレクトリのリポジトリがあると、Claude のパス別状態を共有する点にも注意してください。

#### GitHub とのやり取り

コンテナに GitHub の HTTPS 用資格情報を置いていないため、コンテナ内のエージェントは `gh` を使えません。private リポジトリの clone や push は、資格情報を持つホスト側で行います（作業ツリーはマウントで共有されます。public リポジトリは HTTPS ならコンテナ内からも clone できます）。

Issue と PR は、ホスト側で対象リポジトリから `issues-pull` / `issues-push` / `pr-create` を実行すると（`jumpstarter/bin` を `PATH` に入れるか、フルパスで呼びます）、`.local/` 配下の `.md` としてやり取りできます。前提とファイル形式は [bin/README.md](bin/README.md) を参照してください。

#### VS Code なしで使う: devcontainer CLI + SSH

VS Code を使わない場合（リモートホストや、Remote-SSH などの SSH 接続で使うエディタ）は、[devcontainer CLI](https://github.com/devcontainers/cli)（`npm install -g @devcontainers/cli`）でコンテナを起動し、SSH で接続します。SSH の経路は `docker exec` のため、接続元から対象コンテナへ `docker exec` できる必要があります。

ログインを許可する公開鍵を `.devcontainer/ssh/vscode` に置きます（gitignore 済み）。`vscode` はコンテナ内のユーザー名で、authorized_keys 形式の 1 ファイルです。複数の鍵を許可するには行を追記します。

```bash
cp ~/.ssh/<key>.pub <jumpstarterのパス>/.devcontainer/ssh/vscode
```

スコープディレクトリを指定してコンテナを起動します（リンク済みの `.devcontainer` が定義になります）。ssh config に書くコンテナ名を固定したいので、`COMPOSE_PROJECT_NAME` を指定します（省略するとツールが決めた名前になります）。成功すると `"outcome":"success"` と使用した `composeProjectName` を含む結果が出力され、`docker ps` に `my-devcontainer-workspace-1` と `my-devcontainer-gateway-1` が現れます。

```bash
COMPOSE_PROJECT_NAME=my-devcontainer devcontainer up --workspace-folder <スコープディレクトリ>
```

`~/.ssh/config` にコンテナを登録し、接続して開発します:

```
Host my-devcontainer
  User vscode
  ProxyCommand docker exec -u root -i my-devcontainer-workspace-1 /usr/sbin/sshd -i
  UserKnownHostsFile /dev/null
  StrictHostKeyChecking no
  LogLevel ERROR
```

```bash
ssh my-devcontainer
cd /workspaces/<your-repo>
claude
```

ポートは publish しません。認証は公開鍵のみで、経路がローカルの Docker デーモンでネットワークを経由しないため、ホスト鍵検証は無効にしています。つながらないときは、`docker ps` でコンテナ名と稼働状態を、`ssh -v` で鍵の提示を確認してください。

コンテナ内の開発サーバーへは SSH のポートフォワードで届きます（例: `ssh -L 5173:localhost:5173 my-devcontainer`）。追加のスコープは、それぞれプロジェクト名を付けて起動し、`~/.ssh/config` エントリの `ProxyCommand` をそのコンテナ名（例: `oss-workspace-1`）に向けます:

```bash
COMPOSE_PROJECT_NAME=oss devcontainer up --workspace-folder ~/oss
```

### `~/.claude` にリンクして使う

dev container を使わず、`claude-home/` を Claude Code のユーザーレベル設定ディレクトリ（`~/.claude`。`CLAUDE_CONFIG_DIR` を設定しているならその先）にシンボリックリンクしても使えます。Claude Code は同梱資産をそこから読みます。コンテナ利用時と同じく、実行時の変更は checkout への git diff になり、更新は `git pull` で追随できます。ネットワーク隔離やランタイムは付きません。既存の設定ディレクトリは先に退避し、残したいファイル（`.credentials.json` など）は checkout 側へ移してください（初回にログインし直しても構いません）。

```bash
git clone https://github.com/raiich/jumpstarter.git
ln -s "$PWD/jumpstarter/claude-home" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
claude
```

---

## ワークフロー

セットアップできたら、`claude` を起動して普段どおり開発するだけです。同梱の Rules / Skills は発動条件に合えば自動で働き、`/名前` で明示的に呼び出すこともできます。

### 機能をスケッチして受け入れまで運ぶ

要求から受け入れまでを、人間が判断するゲートで区切った 2 つのスキルで運びます。各スキルは前のゲートの成果物（スタブ・テスト・コミット）だけを入力に取るので、ゲートで会話を切っても次の起動から続けられます。

`/sketch-feature` は、要求を独立した設計書ではなく**ビルドが通るスケッチ**——doc コメント付きの public 型・シグネチャと、未実装のうちは明示的に失敗するテスト——へ起こします。スタブ作成はサブエージェントへ委譲し、レビューを通したうえで「何を作るか・どう検証するか」を提示して停止します。

```
/sketch-feature 一覧画面が遅いので速くしたい
```

承認したら `/implement-feature` が、未実装マーカーを起点にユニット単位の TDD でスタブを実装に変え、レビュー・検証・強度確認を通して受け入れを提示します。委譲先の探索ログとテストの試行錯誤は戻らないため、長い実行でもコンテキストは判断とレビュー結果に留まります。

```
/implement-feature 一覧取得のスタブを実装して
```

受け入れに NG を返したときは、戻り先（スケッチか実装か）を提示して終わります。設計の考え方は [sketch-feature の README](claude-home/skills/sketch-feature/README.md) を参照してください。

### 設定を継続的に改善する

`/kaizen` は、セッションで起きた問題を観測し、なぜなぜ分析で根本原因を特定して、設定の改善で再発を防ぎます:

```
/kaizen                       セッション全体を観測対象に
/kaizen <問題の記述>           特定の問題に焦点を絞る
```

`/import-best-practices` は、ネット上のベストプラクティスを取り込みます:

```
/import-best-practices   https://... の記事のベストプラクティスを取り込みたい
```

---

## 同梱の `claude-home/` の構成

`claude-home/settings.json` は出力スタイルの既定を `doya-kouhai-kawaii`（くだけた口調のペルソナ）に設定しています。変更は `/config` から行えます。

### 頑張らないための Rules

毎回指示しなくても、一定の品質基準で動作するためのルール群です (`claude-home/rules/`)。

- 冗長な出力を頑張って読み解く必要はありません → **writing-style**
- 迎合・未検証の主張を頑張って訂正する必要はありません → **no-sycophancy**
- コミット履歴から憶測された意図を頑張って訂正する必要はありません → **no-intent-from-history**

### 頑張らないための Skills

明示的に呼び出すワークフローに加え、日々の摩擦を減らすスキル群です (`claude-home/skills/`)。

- 中途半端な修正や曖昧な変更依頼で頑張る必要はありません → **fix-well**（曖昧なら着手前に解釈を 1 つに確定し、関連箇所も整合性を保って修正）
- 1 つの視点で頑張って考え抜く必要はありません → **hyper-think**（並列マルチエージェントでレビュー / 発想）
- ドキュメントをいきなり最終文で頑張って書く必要はありません → **sketch-doc**（スケルトンで起こして肉付けへ引き継ぎ）
- 公開前の機微情報チェックで頑張る必要はありません → **publish-gate**（差分から認証情報・個人情報・内部参照を走査）

---

## カスタマイズ

同梱の資産はプロジェクトに合わせて調整できます。`claude-home/skills/` や `claude-home/rules/` へのファイル追加のほか、`/kaizen` / `/import-best-practices`（[ワークフロー](#ワークフロー)参照）で改善できます。
