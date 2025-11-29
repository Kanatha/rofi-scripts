#!/bin/sh
set -eu

terminal="/usr/bin/ghostty"  # full path is safest for Hyprland
repos_dir="/home/luka/repos" # your repos live here
prompt="Projects:"
rofi_flags="-dmenu -i -p ${prompt} -matching fuzzy -no-custom"

if [ ! -d "$repos_dir" ]; then
  notify-send "No repos directory found at $repos_dir"
  exit 1
fi

repos="$(find "$repos_dir" -maxdepth 1 -type d ! -path "$repos_dir" | sort)"
[ -n "$repos" ] || {
  notify-send "No repositories found in $repos_dir"
  exit 0
}

chosen="$(printf '%s\n' "$repos" | xargs -n1 basename | rofi $rofi_flags)"
[ -n "$chosen" ] || exit 0
dir="$repos_dir/$chosen"

session_name="$(basename "$chosen")"

if tmux has-session -t "$session_name" 2>/dev/null; then
  exec "$terminal" -e tmux attach -t "$session_name"
else
  exec "$terminal" -e tmux new-session -s "$session_name" -c "$dir"
fi
