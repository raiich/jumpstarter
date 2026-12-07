# Dev Container

2 つの docker-compose サービスでエージェントの egress を隔離する。マウントとその理由は[docker-compose.yml](docker-compose.yml) に行ごとに書いてある。

```mermaid
graph LR
    subgraph internal ["internal network (no internet route)"]
        W[workspace]
    end
    W -->|"HTTP(S)_PROXY"| G["gateway (squid)"]
    G --> I((internet))
```

- `workspace` — エージェントが開発するコンテナ。`internal` ネットワークにだけ接続するので、root であってもすべての egress が gateway を通る。
- `gateway` — squid。既定で拒否し、[gateway/acl/allowed-domains.acl](gateway/acl/allowed-domains.acl) のドメインだけを通す。
- 隔離するのはネットワークの egress だけで、マウントしたリポジトリのディレクトリは読み書きできる。

## SSH アクセス

ポートは公開しない（`internal: true` のネットワークにだけ属するサービスでは、公開ポートが機能しない）。接続ごとにホストから `docker exec ... sshd -i` を実行する。inetd モードは stdio 越しに 1 接続を処理し、接続ごとに `sshd_config` を読み直す。ホスト鍵と `/run/sshd` はイメージのビルド時に openssh-server パッケージから作られ、再起動後も残る（コンテナ内の `/run` は tmpfs ではない）。
