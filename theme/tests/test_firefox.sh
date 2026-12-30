#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
HOME="$(mktemp -d)"; export HOME
trap 'rm -rf "$HOME"' EXIT
base="$HOME/Library/Application Support/Firefox"
p="$base/Profiles/one"
ff=stow/firefox/.local/bin/install-firefox-theme
mkdir -p "$HOME/.config" "$p/chrome"
ln -s "$PWD/stow/firefox/.config/firefox-theme" "$HOME/.config/firefox-theme"
printf '[General]\nVersion=2\n' > "$base/profiles.ini"
if "$ff" 2>/dev/null; then echo 'accepted missing default profile'; exit 1; fi
[ ! -L "$base/chrome" ]
printf '[InstallX]\nDefault=Profiles/one\n' >> "$base/profiles.ini"
echo custom > "$p/user.js"
echo custom > "$p/chrome/userChrome.css"
touch "$p/chrome/other.css"
if "$ff" 2>/dev/null; then echo 'overwrote user settings'; exit 1; fi
[ ! -e "$p/chrome/colors.css" ]
"$ff" --dry-run --backup
[ ! -L "$p/user.js" ]
"$ff" --backup
"$ff"
[ -L "$p/chrome/userChrome.css" ] && [ -s "$p/user.js" ] || exit 1
"$ff" --uninstall
[ "$(cat "$p/user.js")" = custom ]
[ "$(cat "$p/chrome/userChrome.css")" = custom ]
[ -f "$p/chrome/other.css" ]
[ ! -L "$p/chrome/colors.css" ]
