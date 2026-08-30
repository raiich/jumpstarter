# Dev Container

Two docker-compose services isolate agent egress; mounts and their rationale are documented per line in
[docker-compose.yml](docker-compose.yml).

```mermaid
graph LR
    subgraph internal ["internal network (no internet route)"]
        W[workspace]
    end
    W -->|"HTTP(S)_PROXY"| G["gateway (squid)"]
    G --> I((internet))
```

- `workspace` — the container the agent develops in; attached only to the `internal` network, so all
  egress goes through the gateway even for root.
- `gateway` — squid; deny-by-default, passing only the domains in
  [gateway/acl/allowed-domains.acl](gateway/acl/allowed-domains.acl).
- Isolation covers network egress only — the mounted repo directories stay read/write.

## SSH Access

No port is published (a service only on an `internal: true` network gets no working published ports).
Each connection runs `docker exec ... sshd -i` from the host: inetd mode serves one connection over
stdio and rereads `sshd_config` per connection. Host keys and `/run/sshd` come from the openssh-server
package at image build and survive restarts (`/run` is not a tmpfs in containers).
