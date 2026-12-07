# ローカルの Dev Container Feature

各サブディレクトリが devcontainer feature（`devcontainer-feature.json` + `install.sh`）で、`devcontainer.json` から `./features/<name>` として参照する。feature はリポジトリをまたいだ再利用の単位で、利用側のリポジトリは feature のディレクトリをコピーする（レジストリには公開しない）。そのため `install.sh` はこのリポジトリの workspace イメージに依存してはならない。
