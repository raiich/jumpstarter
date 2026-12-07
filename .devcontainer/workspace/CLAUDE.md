# Workspace イメージ

エージェントが開発するコンテナの Dockerfile。最小限に保ち、ツールチェーンとツールは `devcontainer.json` の feature として入れる。ここにレイヤーを足す前に、ローカルの feature を検討する。この Dockerfile が届くのはこのリポジトリのコンテナだけだが、feature は他のリポジトリへコピーできる（[../features/CLAUDE.md](../features/CLAUDE.md) を参照）。
