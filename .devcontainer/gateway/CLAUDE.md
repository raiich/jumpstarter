# Egress Gateway

Squid。internal ネットワークからインターネットへの唯一の橋渡し。既定で拒否し、[acl/allowed-domains.acl](acl/allowed-domains.acl) と gitignore された `acl/allowed-domains.local.acl`（個人用の追加分。書式は同じ）のドメインだけを通す。書式・変更の反映方法・拒否されたリクエストの確認方法は追跡対象ファイルのヘッダーに書いてある。イメージのビルド（feature のインストーラーを含む）はホストのビルドネットワークで動くので、ここではフィルタされない。
