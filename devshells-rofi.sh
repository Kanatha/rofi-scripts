#!/usr/bin/env bash

DEV_DIR="$HOME/devshells"
TEMPLATE="$DEV_DIR/.template.nix"
mkdir -p "$DEV_DIR"

devshells=()
while IFS= read -r dir; do
  devshells+=("$(basename "$dir")")
done < <(find "$DEV_DIR" -mindepth 1 -maxdepth 1 -type d | sort)

menu_items=("  Create devshell" "${devshells[@]}")
chosen=$(printf '%s\n' "${menu_items[@]}" | rofi -dmenu -i -p "Select devshell")

case "$chosen" in
"  Create devshell")
  name=$(echo "" | rofi -dmenu -p "Enter new devshell name")
  [ -z "$name" ] && exit 0

  newdir="$DEV_DIR/$name"
  mkdir -p "$newdir"
  cp "$TEMPLATE" "$newdir/flake.nix"

  export devshell_name="$name"
  CURRENT_DIR="$PWD"

  ghostty -e bash -c "
    nvim '$newdir/flake.nix';
    cd '$CURRENT_DIR';
    nix develop '$newdir';
    exec zsh;
    export devshell_name
  "
  ;;

"")
  exit 0
  ;;

*)
  shell_path="$DEV_DIR/$chosen"
  [ ! -f "$shell_path/flake.nix" ] && {
    echo "❌ No flake.nix found"
    exit 1
  }

  export devshell_name="$chosen"
  CURRENT_DIR="$PWD"

  ghostty -e bash -c "
    cd "$shell_path";
    nix develop "$shell_path";
    exec zsh;
    export devshell_name
  "
  ;;
esac
