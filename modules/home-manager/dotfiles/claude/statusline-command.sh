#!/bin/bash
# Claude Code status line
# Shows: current directory | git branch/repo info | model name | context % remaining | time

input=$(cat)

# --- Directory ---
dir=$(echo "$input" | jq -r '.workspace.current_dir')
dir_display=$(basename "$dir")

# --- Git branch / repo info ---
git_info=""
if git -C "$dir" --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git -C "$dir" --no-optional-locks branch --show-current 2>/dev/null)
  if [ -z "$branch" ]; then
    branch=$(git -C "$dir" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  fi
  repo=$(echo "$input" | jq -r '.workspace.repo | if . then .owner + "/" + .name else empty end')
  if [ -n "$repo" ]; then
    git_info="${repo}(${branch})"
  elif [ -n "$branch" ]; then
    git_info="${branch}"
  fi
fi

# --- Model name ---
model=$(echo "$input" | jq -r '.model.display_name')

# --- Context window usage (% remaining) ---
remaining=$(echo "$input" | jq -r '.context_window.remaining_percentage // empty')
if [ -n "$remaining" ]; then
  ctx_display=$(printf "%.0f%% left" "$remaining")
else
  ctx_display="n/a"
fi

# --- Time ---
time_display=$(date +%H:%M:%S)

# --- Colors (dim palette, safe on dark/light terminals) ---
DIM="\033[2m"
CYAN="\033[2;36m"
GREEN="\033[2;32m"
YELLOW="\033[2;33m"
MAGENTA="\033[2;35m"
RESET="\033[0m"

out="${CYAN}${dir_display}${RESET}"
if [ -n "$git_info" ]; then
  out="${out} ${DIM}|${RESET} ${GREEN}${git_info}${RESET}"
fi
out="${out} ${DIM}|${RESET} ${MAGENTA}${model}${RESET}"
out="${out} ${DIM}|${RESET} ${YELLOW}${ctx_display}${RESET}"
out="${out} ${DIM}|${RESET} ${DIM}${time_display}${RESET}"

printf "%b" "$out"
