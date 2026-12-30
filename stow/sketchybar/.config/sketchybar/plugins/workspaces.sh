#!/usr/bin/env bash
. "${0%/*}/env.sh"
. "$HOME/.local/state/rose-pine/colors.sh" 2>/dev/null || true
. "${0%/*}/app_icon.sh"

focused="${FOCUSED_WORKSPACE:-}"
if [ -z "$focused" ]; then
  focused="$(aerospace list-workspaces --focused 2>/dev/null)" || exit 0
fi
# A failed query should leave the previous display intact.
wins="$(aerospace list-windows --all --format '%{workspace}%{tab}%{app-name}' 2>/dev/null)" || exit 0
# Indexed arrays support the system Bash 3.2. Slot 11 is the scratchpad.
counts=() icons=() shown=() icon=""
while IFS=$'\t' read -r sid app; do
  case "$sid" in [1-9]|10) idx="$sid" ;; S) idx=11 ;; *) continue ;; esac
  [ -n "$app" ] || continue
  counts[idx]=$((counts[idx] + 1))
  (( shown[idx] < 3 )) || continue
  app_icon "$app"
  case "${icons[idx]}" in *"$icon"*) continue ;; esac
  icons[idx]+="$icon"
  shown[idx]=$((shown[idx] + 1))
done <<< "$wins"

args=()
for sid in 1 2 3 4 5 6 7 8 9 10 S; do
  idx="${sid/S/11}"
  args+=(--set "workspace.$sid")
  if [ "$sid" = "$focused" ]; then
    bg="$RP_IRIS"; fg="${RP_ON_ACCENT:-0xff191724}"
  elif (( counts[idx] )); then
    bg="$RP_OVERLAY"; fg="$RP_TEXT"
  else
    args+=(drawing=off)
    continue
  fi
  tag="$sid"
  if (( counts[idx] > 1 )); then tag="${sid}·${counts[idx]}"; fi
  args+=(drawing=on "icon=$tag" "label=${icons[idx]:- }" ${bg:+background.color=$bg}
         ${fg:+icon.color=$fg} ${fg:+label.color=$fg})
done
sketchybar "${args[@]}" 2>/dev/null
exit 0
