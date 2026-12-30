#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
HOME="$(mktemp -d)"; export HOME ROSEPINE_NOW_MIN=720 ROSEPINE_DRY_RUN=1
trap 'rm -rf "$HOME"' EXIT
sw=theme/bin/rosepine-switch
s="$HOME/.local/state/rose-pine"
"$sw" lock dark
for f in fzf.sh lazygit.yml delta.gitconfig mode colors.sh tmux.conf starship.toml startpage.css startpage-dawn.css startpage-main.css; do
  cp "$s/$f" "$HOME/expected"
  echo broken > "$s/$f"
  "$sw" tick
  cmp "$s/$f" "$HOME/expected"
  rm "$s/$f"
  "$sw" tick
  cmp "$s/$f" "$HOME/expected"
done
"$sw" refresh
[ "$("$sw" status)" = 'main (locked)' ]
"$sw" status --verbose | grep -q 'locked'
"$sw" lock auto
"$sw" main
if "$sw" lock invalid 2>/dev/null; then exit 1; fi
[ "$("$sw" status)" = 'main (pinned)' ]
"$sw" refresh
[ "$("$sw" status)" = 'main (pinned)' ]
if "$sw" location 40N -74 2>/dev/null; then exit 1; fi
# Concurrent toggles must each read the previous completed mode.
"$sw" auto
"$sw" toggle & pid=$!
"$sw" toggle
wait "$pid"
[ "$("$sw" status)" = dawn ]
grep -q 'RP_BASE=0xfffaf4ed' "$s/colors.sh"
grep -q 'base: #faf4ed' "$s/startpage.css"
