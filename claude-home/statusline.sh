#!/usr/bin/env bash
set -euo pipefail

# input: https://code.claude.com/docs/en/statusline
input=$(cat)

# An empty string is truthy in jq, so `//` would keep it over the fallback: an
# empty current_dir reaching `git -C ""` resolves to whatever repository the hook
# runs from and prints a branch unrelated to the displayed directory.
MODEL=$(jq -r 'first((.model.display_name, "?") | select(. != null and . != ""))' <<<"$input")
DIR=$(jq -r 'first((.workspace.current_dir, .cwd, ".") | select(. != null and . != ""))' <<<"$input")
# Reasoning effort: the key is absent for a model that has no effort setting
EFFORT=$(jq -r '.effort.level // ""' <<<"$input")
# Usage (%): prefer used_percentage, else derive from remaining. Treat as 0 before the first API response
USED=$(jq -r '(.context_window.used_percentage // (100 - (.context_window.remaining_percentage // 100))) | floor' <<<"$input")
[ "$USED" -lt 0 ] && USED=0; [ "$USED" -gt 100 ] && USED=100

# $'...' expands the escapes here so the final printf can use %s: a backslash
# in a directory or branch name must not be read as an escape sequence.
CYAN=$'\033[36m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RED=$'\033[31m'; MAGENTA=$'\033[35m'; DIM=$'\033[2m'; RESET=$'\033[0m'

# Render usage as a width-10 bar (1/8 per cell: fractional remainder drawn with a partial block). Red when high
if   [ "$USED" -ge 90 ]; then BAR_COLOR="$RED"
elif [ "$USED" -ge 70 ]; then BAR_COLOR="$YELLOW"
else BAR_COLOR="$GREEN"; fi
WIDTH=10
BLOCKS=('░' '▏' '▎' '▍' '▌' '▋' '▊' '▉' '█')   # index 0 = no remainder, drawn as the empty cell; 8 = full block
FULL=$(( USED * WIDTH / 100 ))                  # filled cells
FRAC=$(( (USED * WIDTH % 100) * 8 / 100 ))      # quantize remainder to 0..7
printf -v FILL "%${FULL}s"; BAR="${FILL// /█}"
if [ "$FULL" -lt "$WIDTH" ]; then
  BAR+="${BLOCKS[FRAC]}"
  printf -v PAD "%$(( WIDTH - FULL - 1 ))s"; BAR+="${PAD// /░}"
fi

# Shortening slices per character, so a C/POSIX ctype would count bytes and cut a
# multibyte path mid-character, emitting invalid UTF-8. Adopt a UTF-8 locale the
# host has; with none, the path is left whole rather than corrupted.
case ${LC_ALL:-${LC_CTYPE:-${LANG:-}}} in
  *[Uu][Tt][Ff]*) UTF8=1 ;;
  *) UTF8=0
     for LOC in C.UTF-8 C.utf8 en_US.UTF-8; do
       if locale -a 2>/dev/null | grep -qxF "$LOC"; then export LC_ALL=$LOC; UTF8=1; break; fi
     done ;;
esac

# Terminal columns of $1, into COLS: an East Asian wide character occupies two.
# `printf %d "'c"` yields the code point of a character under a UTF-8 ctype. The
# result comes back in a variable rather than on stdout because the shortening
# loop below calls this per character, and a subshell each time is measurable
COLS=0
cols() {
  local S=$1 N=0 I CP
  for ((I = 0; I < ${#S}; I++)); do
    printf -v CP '%d' "'${S:I:1}"
    if (( (CP >= 0x1100 && CP <= 0x115F) || (CP >= 0x2E80 && CP <= 0xA4CF) ||
          (CP >= 0xAC00 && CP <= 0xD7A3) || (CP >= 0xF900 && CP <= 0xFAFF) ||
          (CP >= 0xFE30 && CP <= 0xFE6F) || (CP >= 0xFF00 && CP <= 0xFF60) ||
          (CP >= 0xFFE0 && CP <= 0xFFE6) || (CP >= 0x1F300 && CP <= 0x1FAFF) )); then N=$((N + 2)); else N=$((N + 1)); fi
  done
  COLS=$N
}

# Directory: home-relative. Beyond MAX_DIR_COLS, shorten leading components to their initial (fish-style), then elide from the left
MAX_DIR_COLS=40
DIR_DISP=$DIR
if [ -n "${HOME:-}" ]; then DIR_DISP=${DIR/#"$HOME"/\~}; fi
cols "$DIR_DISP"
if [ "$UTF8" = 1 ] && [ "$COLS" -gt "$MAX_DIR_COLS" ]; then
  IFS='/' read -ra PARTS <<<"$DIR_DISP"
  for ((i = 0; i < ${#PARTS[@]} - 1; i++)); do
    P=${PARTS[i]}
    [ -n "$P" ] || continue
    # keep the dot for hidden directories
    if [ "${P:0:1}" = "." ]; then PARTS[i]=${P:0:2}; else PARTS[i]=${P:0:1}; fi
  done
  DIR_DISP=$(IFS='/'; printf '%s' "${PARTS[*]}")
  # Still over after the initials: drop leading characters until the tail plus
  # the one-column ellipsis fits
  cols "$DIR_DISP"; W=$COLS
  if [ "$W" -gt "$MAX_DIR_COLS" ]; then
    while [ "$W" -gt $((MAX_DIR_COLS - 1)) ]; do
      cols "${DIR_DISP:0:1}"; W=$(( W - COLS ))
      DIR_DISP=${DIR_DISP:1}
    done
    DIR_DISP="…$DIR_DISP"
  fi
fi

BRANCH=$(git -C "$DIR" branch --show-current 2>/dev/null || true)
GIT_SEG=""
# The parentheses stay in the directory's color: they delimit the directory segment, only the branch name is its own value
[ -n "$BRANCH" ] && GIT_SEG=" (${MAGENTA}${BRANCH}${RESET})"

# Effort stays in the model color but dimmed: it qualifies the model rather than standing as its own segment
EFFORT_SEG=""
[ -n "$EFFORT" ] && EFFORT_SEG=" ${DIM}${EFFORT}"

# Last-update marker: script run time (updates on events, frozen while idle). Show TZ too so prompt time can be derived from response time - duration
TS=$(TZ=Asia/Tokyo date '+%H:%M %Z')

printf '%s\n' "${CYAN}${MODEL}${EFFORT_SEG}${RESET} ${DIM}·${RESET} ${DIR_DISP}${GIT_SEG} ${DIM}·${RESET} ${BAR_COLOR}${BAR} ${USED}%${RESET} ${DIM}· ${TS}${RESET}"
