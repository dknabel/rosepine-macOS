#!/usr/bin/env bash
sketchybar --add item media left \
  --set media update_freq=15 display="$WIDE" drawing=off icon.color="${RP_MARK_TEXT:-$RP_GOLD}" label.color="${RP_MARK_TEXT:-$RP_GOLD}" \
    script="$CONFIG_DIR/plugins/media.sh" \
  --subscribe media media_change
