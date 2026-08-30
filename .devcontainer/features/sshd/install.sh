#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends openssh-server
rm -rf /var/lib/apt/lists/*

# Access is a per-connection `docker exec ... sshd -i` from the host; no daemon
# runs, so this feature declares no entrypoint. The package install generates
# the host keys and /run/sshd, and /run is not a tmpfs in containers, so both
# survive restarts.

# sshd_config is first-match-wins: the Include must precede the stock settings
# for the drop-in to override them. Debian ships it that way; insert only when
# the base image's config lacks it.
grep -qxF 'Include /etc/ssh/sshd_config.d/*.conf' /etc/ssh/sshd_config \
  || sed -i '1i Include /etc/ssh/sshd_config.d/*.conf' /etc/ssh/sshd_config

mkdir -p /etc/ssh/sshd_config.d
cat > /etc/ssh/sshd_config.d/jumpstarter.conf <<'CONF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
# Keys come from the read-only .devcontainer/ssh mount when present; the
# home-dir default is kept as a fallback.
AuthorizedKeysFile /etc/ssh/authorized_keys.d/%u .ssh/authorized_keys
CONF
