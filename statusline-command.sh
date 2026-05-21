#!/bin/sh
# Claude Code status line
input=$(cat)

# Colors (bold variants for white terminal background)
CYAN='\033[1;34m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
ORANGE='\033[1;38;5;208m'
DARK_GRAY='\033[1;30m'
RESET='\033[0m'

# Line 1: CONTEXT progress bar + percentage (omit if no context data)
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
if [ -n "$used" ]; then
  used_int=$(printf "%.0f" "$used")
  bar_width=24
  filled=$(( used_int * bar_width / 100 ))
  empty=$(( bar_width - filled ))

  # Split filled into green portion (~60%) and yellow remainder
  green_count=$(( filled * 60 / 100 ))
  yellow_count=$(( filled - green_count ))

  # Build bar string
  bar=""
  i=0
  while [ "$i" -lt "$green_count" ]; do
    bar="${bar}${GREEN}⛁ "
    i=$(( i + 1 ))
  done
  i=0
  while [ "$i" -lt "$yellow_count" ]; do
    bar="${bar}${YELLOW}⛁ "
    i=$(( i + 1 ))
  done
  i=0
  while [ "$i" -lt "$empty" ]; do
    bar="${bar}${DARK_GRAY}⛁ "
    i=$(( i + 1 ))
  done
  bar="${bar}${RESET}"

  # Percentage color: yellow if > 80%, green otherwise
  if [ "$used_int" -gt 80 ]; then
    pct_color="$YELLOW"
  else
    pct_color="$GREEN"
  fi

  # Format a token count as abbreviated string: >= 1000 -> X.Xk (drop trailing .0), else as-is
  fmt_tokens() {
    awk -v n="$1" 'BEGIN {
      if (n >= 1000) {
        val = n / 1000
        s = sprintf("%.1f", val)
        sub(/\.0$/, "", s)
        print s "k"
      } else {
        print n
      }
    }'
  }

  # Token stats: In, Out, Cached, Total (omit each if null/missing)
  in_tokens=$(echo "$input" | jq -r '.context_window.total_input_tokens // empty')
  out_tokens=$(echo "$input" | jq -r '.context_window.total_output_tokens // empty')
  cache_tokens=$(echo "$input" | jq -r '.context_window.cache_read_input_tokens // empty')

  token_parts="${DARK_GRAY}Used:${RESET} ${pct_color}${used_int}%${RESET}"
  [ -n "$in_tokens" ]    && token_parts="${token_parts} | ${ORANGE}In:${RESET} $(fmt_tokens "$in_tokens")"
  [ -n "$out_tokens" ]   && token_parts="${token_parts} | ${YELLOW}Out:${RESET} $(fmt_tokens "$out_tokens")"
  [ -n "$cache_tokens" ] && token_parts="${token_parts} | ${CYAN}Cached:${RESET} $(fmt_tokens "$cache_tokens")"
  if [ -n "$in_tokens" ] && [ -n "$out_tokens" ]; then
    total=$(( in_tokens + out_tokens ))
    token_parts="${token_parts} | ${YELLOW}Total:${RESET} $(fmt_tokens "$total")"
  fi

  printf '%b\n' "CONTEXT: ${bar}"
  printf '%b\n' "${DARK_GRAY}─────────────────────────────────────────────────────────────${RESET}"
  printf '%b\n' "${token_parts}"
  printf '%b\n' "${DARK_GRAY}─────────────────────────────────────────────────────────────${RESET}"
fi

# Line 2: datetime, PWD, and Branch in cyan
date_str=$(date "+%Y-%m-%d %H:%M:%S")
line2="${CYAN}${date_str}${RESET}"
line2="${line2} | ${CYAN}PWD: $(basename "$PWD")${RESET}"
branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
if [ -n "$branch" ]; then
  line2="${line2} | ${CYAN}Branch: ${branch}${RESET}"
fi
printf '%b\n' "$line2"
