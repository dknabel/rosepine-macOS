#!/bin/bash
# Use real Stow, but never touch real services, packages, profiles or preferences.
set -euo pipefail
cd "$(dirname "$0")/../.."
# Keep verbose Stow plans available for diagnosing a failed test.

tmp="$(mktemp -d)"
trap 'if [ "$?" -ne 0 ]; then tail -30 "$tmp/install.log" >&3; fi; rm -rf "$tmp"' EXIT
exec 3>&2 > "$tmp/install.log" 2>&1
export HOME="$tmp/home" PATH="$tmp/bin:$PATH" ROSEPINE_DRY_RUN=1 LAUNCHCTL="$tmp/bin/launchctl"
mkdir -p "$HOME/.config/ghostty" "$tmp/bin"
for cmd in brew launchctl open pgrep tmux starship; do
  printf '#!/bin/sh\necho "%s $*" >> "$HOME/calls"\n' "$cmd" > "$tmp/bin/$cmd"
  chmod +x "$tmp/bin/$cmd"
done
echo conflict > "$HOME/.config/ghostty/config"
if ./bootstrap.sh --dark > "$tmp/out" 2>&1; then exit 1; fi
[ ! -e "$HOME/calls" ] || { echo 'called brew before checking conflicts'; exit 1; }
rm "$HOME/.config/ghostty/config"
echo 'export KEEP=yes' > "$HOME/.zshrc"
./bootstrap.sh --dark --dry-run
[ ! -e "$HOME/calls" ] && [ ! -L "$HOME/.local/bin/rosepine-switch" ] || exit 1
profile="$HOME/Library/Application Support/Firefox"
mkdir -p "$profile/Profiles/test"
printf '[InstallX]\nDefault=Profiles/test\n' > "$profile/profiles.ini"
echo existing > "$profile/Profiles/test/user.js"
./bootstrap.sh --dark --firefox --backup
sw="$HOME/.local/bin/rosepine-switch"
[ "$("$sw" status)" = 'main (locked)' ]
[ -L "$profile/Profiles/test/user.js" ]
echo '# later edit' >> "$HOME/.zshrc"
./bootstrap.sh --auto
[ -e "$HOME/Library/LaunchAgents/com.user.rosepine.plist" ]
"$sw" doctor
rm "$HOME/.config/ghostty/config"
if "$sw" doctor > "$tmp/out"; then echo 'missed broken ghostty install'; exit 1; fi
grep -q ghostty "$tmp/out"
./bootstrap.sh --auto
rm "$HOME/.local/state/rose-pine/delta.gitconfig"
if "$sw" doctor > "$tmp/out"; then exit 1; fi
grep -q delta.gitconfig "$tmp/out"
"$sw" refresh
./bootstrap.sh --uninstall --dry-run
[ -x "$sw" ]
./bootstrap.sh --uninstall
[ ! -L "$sw" ] && [ ! -e "$HOME/Library/LaunchAgents/com.user.rosepine.plist" ] || exit 1
grep -q 'KEEP=yes' "$HOME/.zshrc"
grep -q 'later edit' "$HOME/.zshrc"
! grep -q 'rose-pine rice' "$HOME/.zshrc" || exit 1
[ "$(cat "$profile/Profiles/test/user.js")" = existing ]
./bootstrap.sh --minimal --light
[ ! -L "$HOME/.config/sketchybar/sketchybarrc" ]
[ "$("$sw" status)" = 'dawn (locked)' ]
