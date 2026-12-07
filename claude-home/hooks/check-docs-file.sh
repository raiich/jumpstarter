#!/usr/bin/env bash
# PostToolUse(Write|Edit|Bash) hook: flag an untracked file under a docs/
# directory touched by this call, per the 記述先 in
# rules/writing-style.instructions.md. Advisory — exit 2 reports, not a block.
set -euo pipefail

# stdin is always drained: an unread payload gives the harness EPIPE and the
# report is dropped.
input=$(cat)
# --full-name + -C top: paths are repo-relative whatever the cwd. quotePath
# off so a non-ASCII path is printed as is. Tracked (git-added) files are not
# reported: adding a docs file is the way to accept it.
untracked() {
  git -C "$top" -c core.quotePath=false ls-files --others --exclude-standard --full-name -- "$@" 2>/dev/null
}

case $(jq -r '.tool_name' <<<"$input" 2>/dev/null) in
  Write|Edit)
    file=$(jq -r '.tool_input.file_path // empty' <<<"$input" 2>/dev/null)
    [ -f "$file" ] || exit 0
    # Resolve the repository from the written path, not the cwd: the two can be
    # different repositories when several are mounted side by side.
    top=$(git -C "$(dirname "$file")" rev-parse --show-toplevel 2>/dev/null) || exit 0
    hits=$(untracked "$file" | grep -E '(^|/)docs/' || true)
    how='written by this call'
    ;;
  Bash)
    # Bash carries no file path, so an untracked docs/ file is attributed to the
    # call only when the command names it (heredoc, mv, cp). Naming is not
    # writing (cat, grep), so the report says when to ignore it. A path the
    # command does not spell out repo-relative stays unreported: over-reporting
    # would push the model to delete files the call never touched.
    top=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
    cmd=$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null)
    hits=$(untracked | grep -E '(^|/)docs/' | while IFS= read -r f; do
      case $cmd in *"$f"*) printf '%s\n' "$f" ;; esac
    done || true)
    how='named by this call (ignore this if the call only read it)'
    ;;
  *) exit 0 ;;
esac
[ -n "$hits" ] || exit 0

# Each path is reported once per session: a file that stays untracked while it
# is edited again would otherwise repeat the same report on every call. The
# state is keyed by session, so a later session reports the path again. A
# payload without session_id (a manual run) is always reported.
session=$(jq -r '.session_id // empty' <<<"$input" 2>/dev/null)
if [ -n "$session" ]; then
  git_dir=$(git -C "$top" rev-parse --absolute-git-dir 2>/dev/null) || exit 0
  reported="$git_dir/docs-file-check.reported"
  keyed=$(awk -v s="$session" '{ print s "\t" $0 }' <<<"$hits")
  if [ -s "$reported" ]; then
    keyed=$(grep -vxFf "$reported" <<<"$keyed" || true)
  fi
  [ -n "$keyed" ] || exit 0
  printf '%s\n' "$keyed" >> "$reported" 2>/dev/null || true
  hits=$(cut -f2- <<<"$keyed")
fi

printf 'docs-file-check: untracked file under docs/, %s. A docs/ file holds only
what has no home in code or config: a procedure a human runs by hand (steps that
need permissions or credentials an agent cannot hold), a convention governing
edits across the tree, or a cross-cutting why / alternative that belongs to no
code unit. Anything else moves next to what it applies to -- a comment in the
justfile, Makefile, script, or code -- and what nothing needs is dropped; then
delete the file. Keep it and git add it only if it is one of those three.
%s\n' "$how" "$(sed 's/^/  - /' <<<"$hits")" >&2
exit 2
