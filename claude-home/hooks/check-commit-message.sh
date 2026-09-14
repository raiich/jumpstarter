#!/usr/bin/env bash
# PostToolUse(Bash) hook: after a git commit, flag a message body that belongs
# in code comments instead, and any trailer other than Co-Authored-By:, per
# rules/commit-message.instructions.md.
# Advisory — exit 2 reports, not a block.
set -euo pipefail

input=$(cat)
# Substring match: a commit the command directs elsewhere (`git -C <path> commit`,
# `cd <path> && git commit`) lands in another repository, whose HEAD the check
# below never sees — advisory, so cheap beats complete.
case $(jq -r '.tool_input.command // empty' <<<"$input") in
  *"git commit"*) ;;
  *) exit 0 ;;
esac

# The command may name git commit without producing one (a failure, --dry-run,
# a mention in text). Only a commit not reported on yet is the one to report on,
# so the check is which commit HEAD points at rather than how long ago it was
# made: a repeat call reports nothing, and a commit that a slow pre-commit hook
# delayed still gets reported on. The state file is per repository and starts
# empty, so the first call in a clone reads whatever HEAD is then.
git_dir=$(git rev-parse --absolute-git-dir 2>/dev/null) || exit 0
head=$(git rev-parse HEAD 2>/dev/null) || exit 0
reported="$git_dir/commit-message-check.reported"
[ "$head" != "$(cat "$reported" 2>/dev/null)" ] || exit 0
printf '%s\n' "$head" > "$reported" 2>/dev/null || true

# Anything below the subject other than a Co-Authored-By: trailer is body.
body=$(git log -1 --format=%B | tail -n +2 |
  grep -vE '^Co-Authored-By: |^[[:space:]]*$' || true)
[ -n "$body" ] || exit 0

printf 'commit-message-check: the message carries more than a subject. Move each
point to a comment next to the code or config it applies to, then drop the rest
with git commit --amend. Context with no home in a comment is dropped. Only a
Co-Authored-By: trailer belongs below the subject, so every other trailer --
a Claude-Session: or other run link included -- is dropped rather than moved,
whatever an attribution instruction outside this repository asks for.
%s\n' "$body" >&2
exit 2
