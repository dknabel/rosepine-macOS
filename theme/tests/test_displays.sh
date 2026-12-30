#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
HOME="$(mktemp -d)"; export HOME
trap 'rm -rf "$HOME"' EXIT
CONFIG_DIR="$PWD/stow/sketchybar/.config/sketchybar"
AEROSPACE_CONFIG="$PWD/stow/aerospace/.config/aerospace/aerospace.toml"
export ROSEPINE_DRY_RUN=1
theme/bin/rosepine-switch dawn
sketchybar() {
  if [ "$*" = '--query displays' ]; then
    echo '[{"arrangement-id":1,"frame":{"w":1280}},{"arrangement-id":2,"frame":{"w":1920}}]'
  else
    echo "$*" >> "$HOME/log"
  fi
}
( . "$CONFIG_DIR/sketchybarrc" )
grep -q -- '--bar .*height=36 .*notch_display_height=36' "$HOME/log"
grep -q -- '--set media .*display=2' "$HOME/log"
grep -q -- '--set github .*display=2' "$HOME/log"
[ "$(grep -c 'aerospace_workspace_change front_app_switched' "$HOME/log")" = 1 ]
sed 's/outer.top = .*/outer.top = [{ monitor."built-in" = 22 }, 56]/' "$AEROSPACE_CONFIG" > "$HOME/alt.toml"
AEROSPACE_CONFIG="$HOME/alt.toml"
( . "$CONFIG_DIR/sketchybarrc" )
grep -q -- '--bar .*height=40 .*notch_display_height=38' "$HOME/log"
