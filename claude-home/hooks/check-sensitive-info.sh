#!/usr/bin/env bash
# PostToolUse(Bash) hook: after a git commit, scan the lines it added for
# sensitive values, per skills/publish-gate/references/checklist.md. Patterns
# are the mechanical half only; the agent triages the report against the
# checklist's allow list. Advisory -- exit 2 reports, not a block.
set -euo pipefail

input=$(cat)
# Substring match: a commit the command directs elsewhere (`git -C <path> commit`,
# `cd <path> && git commit`) lands in another repository, whose HEAD the check
# below never sees -- advisory, so cheap beats complete.
case $(jq -r '.tool_input.command // empty' <<<"$input") in
  *"git commit"*) ;;
  *) exit 0 ;;
esac

# The command may name git commit without producing one (a failure, --dry-run,
# a mention in text). Only a commit not scanned yet is the one to scan, so the
# check is which commit HEAD points at rather than how long ago it was made: a
# repeat call reports nothing, and a commit that a slow pre-commit hook delayed
# still gets scanned. The state file is per repository and starts empty, so the
# first call in a clone scans whatever HEAD is then.
top=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
git_dir=$(git rev-parse --absolute-git-dir 2>/dev/null) || exit 0
head=$(git rev-parse HEAD 2>/dev/null) || exit 0
scanned="$git_dir/sensitive-info-check.scanned"
[ "$head" != "$(cat "$scanned" 2>/dev/null)" ] || exit 0
printf '%s\n' "$head" > "$scanned" 2>/dev/null || true

# Added lines only, as `path:line:text`: a value already in the tree is not what
# this commit publishes. -U0 leaves no context lines, so only `+` advances the
# line counter. The prefixes are forced so the file header is `+++ b/<path>`
# whatever diff.noprefix says, and an added line starting with `++ ` is not
# taken for one. A merge commit shows no diff here and drops out below.
added=$(git show --format= --no-color -U0 --src-prefix=a/ --dst-prefix=b/ HEAD 2>/dev/null |
  awk '
    /^\+\+\+ b\// { f=substr($0, 7); next }
    /^@@/         { s=$3; sub(/^\+/, "", s); sub(/,.*/, "", s); ln=s+0; next }
    /^\+/         { print f ":" ln ":" substr($0, 2); ln++ }
  ')
# The checklist quotes the flagged shapes as examples, so it is skipped by path
# and carries no in-file opt-out marker.
added=$(grep -vE 'skills/publish-gate/references/checklist\.md:' <<<"$added" || true)
[ -n "$added" ] || exit 0

# Project-maintained allow list: one ERE per line, `#` comments ignored. Keeps a
# known-safe project reference from being re-triaged on every commit. A line
# that is not a valid ERE is set aside and reported instead of applied: grep
# fails on it, and its empty output would read as "no hits" for the whole scan.
allow_file="$top/.claude/publish-allowlist.txt"
allow=() bad_allow=
if [ -f "$allow_file" ]; then
  while IFS= read -r pat || [ -n "$pat" ]; do
    pat=${pat%$'\r'}
    case $pat in ''|'#'*) continue ;; esac
    if grep -qE -- "$pat" /dev/null 2>/dev/null || [ $? -eq 1 ]; then
      allow+=("$pat")
    else
      bad_allow="$bad_allow  - $pat"$'\n'
    fi
  done < "$allow_file"
fi

report=
scan() {  # $1 = category, $2 = ERE to flag, $3 = ERE marking a flagged match as an allowed form
  local hits pat line n
  # The allowed-form test runs on the flagged match itself, not on the whole
  # line: a word such as `example` in a trailing comment must not hide a real
  # value on the same line. A line stays when any of its matches is not allowed.
  hits=$(grep -iE -- "$2" <<<"$added" | while IFS= read -r line; do
    if grep -oiE -- "$2" <<<"${line#*:*:}" | grep -qivE -- "$3"; then printf '%s\n' "$line"; fi
  done || true)
  for pat in ${allow[@]+"${allow[@]}"}; do
    [ -n "$hits" ] || break
    hits=$(grep -vE -- "$pat" <<<"$hits" || true)
  done
  [ -n "$hits" ] || return 0
  n=$(wc -l <<<"$hits")
  report="$report$1
$(head -5 <<<"$hits" | cut -c1-200 | sed 's/^/  - /')
"
  [ "$n" -le 5 ] || report="$report  - ... and $((n - 5)) more
"
}

# A credential is flagged by assignment shape, not by the word alone: the word
# on its own is the security term and hits on every document about secrets. The
# key name may carry an environment or generation suffix (`access_token_prod`),
# so one is allowed after the keyword; the numeric metadata keys that widening
# lets in (`token_count = 12345678`) are excluded as an allowed form.
scan 'credential' \
  "((secret|token|api[_-]?key|access[_-]?key|password|passwd|credential)([_-][A-Za-z0-9_-]{0,23})?[\"']?[[:space:]]*[:=][[:space:]]*[\"']?[A-Za-z0-9_+/.-]{8,}|BEGIN [A-Z ]*PRIVATE KEY)" \
  "(YOUR_|your-|xxx|placeholder|example|dummy|changeme|redacted|<[A-Za-z_]|\\\$\{?[A-Za-z_]|\*\*\*|[_-](count|len|length|size|limit|expiry|expires|ttl|version|type|name|id)[\"']?[[:space:]]*[:=][[:space:]]*[\"']?[0-9])"
# A version or digest selector reads as an address (`bar@v1.2.io`,
# `image@sha256.dev`), so the part right after the @ rules those out.
scan 'real email' \
  '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.(com|jp|net|org|io|dev|ai)\b' \
  '(example\.(com|org|net)|user@example|noreply@|@v[0-9]|@sha(1|224|256|384|512)[.:])'
scan 'local absolute path' \
  '(/Users/|/home/)[A-Za-z][A-Za-z0-9._-]*' \
  '(/Users/username|/home/vscode|/home/<)'
scan 'private IP' \
  '\b(10(\.[0-9]{1,3}){3}|127(\.[0-9]{1,3}){3}|192\.168(\.[0-9]{1,3}){2}|172\.(1[6-9]|2[0-9]|3[01])(\.[0-9]{1,3}){2})\b' \
  '127\.0\.0\.1'
[ -n "$report" ] || [ -n "$bad_allow" ] || exit 0

# The scanned commit is named because the command may have committed elsewhere
# (`git -C <path>`, a leading `cd`), in which case this repository's HEAD is not
# the commit the command produced.
[ -z "$report" ] || printf 'sensitive-info-check: %s in %s adds lines of these shapes.
Four of the checklist categories are scanned -- credential, real email, local
absolute path, private IP. Internal references, real URLs, personal identifiers
other than email, placeholder hygiene and dev markers are not, so read the diff
for those yourself. Triage each hit below against
skills/publish-gate/references/checklist.md -- drop the allowed forms and the
false positives, and replace a real value with the placeholder set. A credential
that is already committed needs rotation at the source; removing it from tracking
is not enough. A reference that is safe for this project goes into %s so it is
not reported again.
%s' "${head:0:12}" "$top" "${allow_file#"$top"/}" "$report" >&2
[ -z "$bad_allow" ] || printf 'sensitive-info-check: these lines in %s are not valid extended regular
expressions, so they were not applied. Fix them for the allow list to take effect.
%s' "${allow_file#"$top"/}" "$bad_allow" >&2
exit 2
