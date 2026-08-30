# Egress Gateway

Squid, the only bridge from the internal network to the internet. Deny-by-default: only the domains in
[acl/allowed-domains.acl](acl/allowed-domains.acl) and the gitignored `acl/allowed-domains.local.acl` (personal
additions, same format) pass — the tracked file's header documents the format, how changes take
effect, and how to see denied requests. Image builds (including feature installers) run on the host
build network and are not filtered here.
