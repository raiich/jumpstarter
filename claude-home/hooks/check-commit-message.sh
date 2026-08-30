#!/usr/bin/env bash
# PostToolUse(Bash) hook: after a git commit, flag a message body that belongs
# in code comments instead, per rules/commit-message.instructions.md.
# Advisory — exit 2 reports, not a block.
set -euo pipefail

input=$(cat)
# Substring match: flag forms (`git -C <path> commit`) are missed — advisory, so
# cheap beats complete.
case $(jq -r '.tool_input.command // empty' <<<"$input") in
  *"git commit"*) ;;
  *) exit 0 ;;
esac

# The command may name git commit without producing one (a failure, --dry-run,
# a mention in text). Only a commit made just now is the one to report on.
committed_at=$(git log -1 --format=%ct 2>/dev/null) || exit 0
[ $(( $(date +%s) - committed_at )) -lt 60 ] || exit 0

# Anything below the subject other than a Co-Authored-By: trailer is body.
body=$(git log -1 --format=%B | tail -n +2 |
  grep -vE '^Co-Authored-By: |^[[:space:]]*$' || true)
[ -n "$body" ] || exit 0

printf 'commit-message-check: the message carries more than a subject. Move each
point to a comment next to the code or config it applies to, then drop the rest
with git commit --amend. Context with no home in a comment is dropped, and only
a Co-Authored-By: trailer belongs below the subject.
%s\n' "$body" >&2
exit 2
