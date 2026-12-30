#!/usr/bin/env bash
. "${0%/*}/env.sh"
. "$HOME/.local/state/rose-pine/colors.sh" 2>/dev/null || true
settings="$(osascript -e 'set v to get volume settings' -e 'return {output volume of v, output muted of v}' 2>/dev/null)"
vol="${settings%%,*}"
muted="${settings##* }"
case "$vol" in
  ''|*[!0-9]*) sketchybar --set "$NAME" drawing=off 2>/dev/null; exit 0 ;;
esac
if [ "$muted" = "true" ] || [ "$vol" -eq 0 ]; then
  icon=$'\xef\x80\xa6'; label="Muted"
else
  icon=$'\xef\x80\xa8'; label="$vol%"
fi
sketchybar --set "$NAME" drawing=on icon="$icon" ${RP_ROSE:+icon.color=$RP_ROSE} label="$label" 2>/dev/null
exit 0
