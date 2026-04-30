#!/bin/sh
input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // ""')
dir=$(echo "$cwd" | sed "s|^${HOME}|~|")
model=$(echo "$input" | jq -r '.model.display_name // ""')
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
five_h=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
five_h_resets=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
seven_d=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
seven_d_resets=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')

# Colors
RST='\033[0m'
DIM='\033[2m'
GREEN='\033[32m'
CYAN='\033[36m'
YELLOW='\033[33m'
BLUE='\033[34m'
BOLD='\033[1m'

# Build a 20-char progress bar: green filled, dim empty
make_bar() {
  pct="$1"
  filled=$(awk "BEGIN { v=int($pct/5+0.5); if(v>20) v=20; if(v<0) v=0; print v }")
  empty=$((20 - filled))
  bar="${GREEN}"
  i=0; while [ $i -lt $filled ]; do bar="${bar}▰"; i=$((i+1)); done
  bar="${bar}${DIM}"
  i=0; while [ $i -lt $empty ];  do bar="${bar}▱"; i=$((i+1)); done
  bar="${bar}${RST}"
  printf '%b' "$bar"
}

# Format unix epoch as relative time: e.g. "3d 5h"
format_relative() {
  now=$(date +%s)
  diff=$(( $1 - now ))
  [ "$diff" -lt 0 ] && diff=0
  days=$(( diff / 86400 ))
  hours=$(( (diff % 86400) / 3600 ))
  minutes=$(( (diff % 3600) / 60 ))
  seconds=$(( diff % 60 ))
  if [ "$days" -gt 0 ]; then
    echo "${days}d ${hours}h"
  elif [ "$hours" -gt 0 ]; then
    echo "${hours}h ${minutes}m"
  elif [ "$minutes" -gt 0 ]; then
    echo "${minutes}m ${seconds}s"
  else
    echo "${seconds}s"
  fi
}

# Git info
git_part=""
if git -C "$cwd" rev-parse --git-dir >/dev/null 2>&1; then
  branch=$(git -C "$cwd" symbolic-ref --short HEAD 2>/dev/null || git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
  staged=$(git -C "$cwd" --no-optional-locks diff --cached --name-only 2>/dev/null | wc -l | tr -d ' ')
  unstaged=$(git -C "$cwd" --no-optional-locks diff --name-only 2>/dev/null | wc -l | tr -d ' ')
  untracked=$(git -C "$cwd" --no-optional-locks ls-files --others --exclude-standard 2>/dev/null | wc -l | tr -d ' ')

  si=""
  [ "$staged" -gt 0 ]    && si="${si}+${staged}"
  [ "$unstaged" -gt 0 ]  && si="${si} ~${unstaged}"
  [ "$untracked" -gt 0 ] && si="${si} ?${untracked}"
  si=$(echo "$si" | sed 's/^ //')

  if [ -n "$si" ]; then
    git_part=" ${YELLOW}${branch} ${si}${RST}"
  else
    git_part=" ${GREEN}${branch}${RST}"
  fi
fi

# Line 1: dir + git + model + clock
clock_day=$(LC_ALL=en_US.UTF-8 date "+%a.")
clock_hour=$(date "+%H")
clock_md=$(date "+%m/%d")
clock_time=$(date "+%H:%M:%S")
if [ "$clock_hour" -ge 17 ] && [ "$clock_hour" -lt 20 ]; then
  clock_color="${YELLOW}"
else
  clock_color="${DIM}"
fi
printf '%b\n' "${BLUE}${BOLD}${dir}${RST}${git_part} ${DIM}[${model}]${RST}  ${DIM} ${clock_day} ${clock_md}${RST} ${clock_color}${clock_time}${RST}"

# Line 2: context window
if [ -n "$used" ]; then
  bar=$(make_bar "$used")
  pct=$(printf "%5.1f%%" "$used")
  printf '%b\n' "${BOLD}context${RST}  ${bar}  ${CYAN}${pct}${RST}"
fi

# Line 3: current (5h limit)
if [ -n "$five_h" ]; then
  bar=$(make_bar "$five_h")
  pct=$(printf "%5.1f%%" "$five_h")
  reset_part=""
  if [ -n "$five_h_resets" ]; then
    reset_part="  ${DIM}↻ $(format_relative "$five_h_resets")${RST}"
  fi
  printf '%b\n' "${BOLD}current${RST}  ${bar}  ${CYAN}${pct}${RST}${reset_part}"
fi

# Line 4: weekly (7d limit)
if [ -n "$seven_d" ]; then
  bar=$(make_bar "$seven_d")
  pct=$(printf "%5.1f%%" "$seven_d")
  reset_part=""
  if [ -n "$seven_d_resets" ]; then
    reset_part="  ${DIM}↻ $(format_relative "$seven_d_resets")${RST}"
  fi
  printf '%b\n' "${BOLD}weekly${RST}   ${bar}  ${CYAN}${pct}${RST}${reset_part}"
fi
