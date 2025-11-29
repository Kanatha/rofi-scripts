#!/usr/bin/env bash
set -euo pipefail

NOTES_FILE="${NOTES_FILE:-$HOME/.notes}"

[[ -f "$NOTES_FILE" ]] || touch "$NOTES_FILE"

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

perl -0777 -ne '
  while (/<item>(.*?)<\/item>/sg) {
    my $item = $1;
    $item =~ s/\r//g;
    $item =~ s/^\s+|\s+$//g;

    my $desc = "Untitled";
    if ($item =~ /<desc>(.*?)<\/desc>/s) {
      $desc = $1;
      $desc =~ s/\r//g;
      $desc =~ s/^\s+|\s+$//g;
      $desc =~ s/\n/ /g;
      $desc =~ s/\s+/ /g;
    }

    print "$desc\0$item\0";
  }
' "$NOTES_FILE" >"$TMP_DIR/parsed"

DESCS=()
ITEMS=()

while IFS= read -r -d '' DESC && IFS= read -r -d '' ITEM; do
  DESCS+=("$DESC")
  ITEMS+=("$ITEM")
done <"$TMP_DIR/parsed"

MENU=("➕ Add new note" "${DESCS[@]}")
SELECTED_INDEX=$(printf '%s\n' "${MENU[@]}" | rofi -dmenu -i -p "📝 Notes:" -format i) || exit 0

if [[ "$SELECTED_INDEX" == "0" ]]; then
  DESC=$(rofi -dmenu -p "📝 Description:")
  [[ -z "$DESC" ]] && notify-send "❌ No description entered." && exit 0

  BODY=$(rofi -dmenu -p "📄 Note body (Ctrl+Enter to finish):" -multi-line)
  [[ -z "$BODY" ]] && notify-send "❌ No body entered." && exit 0

  {
    echo "<item>"
    echo "<desc>$DESC</desc>"
    echo "$BODY"
    echo "</item>"
    echo
  } >>"$NOTES_FILE"

  notify-send "✅ Note added" "$DESC"
  exit 0
fi

if [[ "$SELECTED_INDEX" -ge 1 ]]; then
  NOTE_INDEX=$((SELECTED_INDEX - 1))
  NOTE="${ITEMS[$NOTE_INDEX]}"
  DESC="${DESCS[$NOTE_INDEX]}"

  CLEAN_NOTE=$(printf '%s' "$NOTE" | perl -0777 -pe 's/<desc>.*?<\/desc>//s' | sed '/^[[:space:]]*$/d')

  if [[ -n "$CLEAN_NOTE" ]]; then
    printf '%s' "$CLEAN_NOTE" | wl-copy --foreground --type text/plain &
    disown
    sleep 0.1
    cliphist store &
    disown
    notify-send "📋 Note copied!" "$DESC"
  else
    notify-send "❌ Error copying note (empty content)."
  fi
else
  notify-send "❌ No note selected."
fi
