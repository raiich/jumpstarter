# Sensitive Information Review

This repository is a **template**: anything committed propagates into every downstream clone, so the bar for "safe to
ship" is stricter than a typical application repo. Review tracked files (mainly `claude-home/`, `.devcontainer/`, and the
root `*.md`) before publishing.

The generic scan — categories, grep patterns, triage, and remediation — is the `publish-gate` skill
(`claude-home/skills/publish-gate/`). This document records only what is specific to publishing **this** template: the
excluded paths, the pre-vetted allowlist, and where leakage tends to appear here.

## Excluded by `.gitignore`

No need to inspect: `.env*`, `*.key`, `*.pem`, `CLAUDE.local.md`, the personal egress allowlist (`allowed-domains.local.acl`), `.DS_Store`, `.idea/`, `.vscode/`, `.local/`,
`.devcontainer/ssh/*` (SSH public keys allowed to log in; only `.gitkeep` is tracked),
`claude-home/` runtime state (Claude Code auth and history; the ignored paths are listed individually, template assets stay tracked). Confirm coverage with `git check-ignore <path>`.

## Pre-Vetted Public References

The repository's known-safe references live in `.claude/publish-allowlist.txt`, the project allowlist the
`publish-gate` checklist and `claude-home/hooks/check-sensitive-info.sh` read; flag only occurrences outside it.
Allowed beyond that file:

- Every entry in `.devcontainer/gateway/acl/allowed-domains.acl` — public vendor / registry / docs domains, vetted when
  added to the egress allowlist
- The placeholder set in `claude-home/rules/writing-style.instructions.md`
- The handle `raiich` outside a URL, and user `vscode` — this repository's owner and the devcontainer account, kept
  out of the file because a bare pattern would also hide a real address containing them

## Where Leakage Typically Appears

- `*.agent.md` / `SKILL.md` examples — security-concept examples may drift into using real values; concrete paths
  can capture the author's specific machine layout
- `.devcontainer/devcontainer.json` / `docker-compose.yml` — the compose project `name` and mount paths often
  carry maintainer defaults
- Any new `docs/development/*.md` that quotes log output or transcripts — likely to embed local paths

When a scan surfaces a new public reference (e.g., a newly added official docs domain), add it to
`.claude/publish-allowlist.txt` so future reviews skip it.
