# Loaded by rosepine-switch for install verification and diagnostics.
# The switch defines root, state, mode, outputs, locked and healthy().
# shellcheck disable=SC2154
check_links() {
  local failed=0 rel package file
  local packages=(ghostty starship theme tmux zsh)
  if [ "$1" = full ]; then packages+=(aerospace borders firefox sketchybar); fi
  for package in "${packages[@]}"; do
    while IFS= read -r -d '' file; do
      rel="${file#"$root/../stow/$package/"}"
      if [ ! -L "$HOME/$rel" ] || ! [ "$HOME/$rel" -ef "$file" ]; then
        echo "Check Stow link $rel"
        failed=1
      fi
    done < <(find "$root/../stow/$package" \( -type f -o -type l \) ! -name .DS_Store -print0)
  done
  if [ "$failed" = 0 ]; then echo "OK $1 Stow links"; fi
  return "$failed"
}

diagnose() {
  local kind="$1" failed=0 file tool app profile
  if healthy; then echo "OK generated files"
  else
    failed=1
    for file in "${outputs[@]}"; do
      if [ ! -s "$state/$file" ]; then echo "Missing $file"; fi
    done
    echo "Generated files missing or changed. Run rosepine-switch refresh."
  fi
  check_links "$kind" || failed=1
  if [ "$mode" = verify ]; then return "$failed"; fi
  for tool in brew stow tmux starship; do
    if command -v "$tool" >/dev/null; then echo "OK $tool"
    else echo "Missing $tool"; failed=1; fi
  done
  if [ -z "$locked" ]; then
    if "${LAUNCHCTL:-launchctl}" print "gui/$(id -u)/com.user.rosepine" >/dev/null 2>&1; then
      echo 'OK automatic schedule'
    else echo 'Missing launch agent'; failed=1; fi
  else echo "Fixed mode $locked"; fi
  if [ "$kind" = full ]; then
    for app in AeroSpace sketchybar borders; do
      if pgrep -ix "$app" >/dev/null 2>&1; then echo "OK $app"
      else echo "Check running app $app"; failed=1; fi
    done
  fi
  if [ -f "$state/firefox-profile" ]; then
    read -r profile < "$state/firefox-profile"
    for file in user.js chrome/userChrome.css chrome/userContent.css chrome/colors.css; do
      if ! [ "$profile/$file" -ef "$HOME/.config/firefox-theme/$file" ]; then
        echo "Check Firefox $file"; failed=1
      fi
    done
  else echo "Firefox profile integration optional"; fi
  return "$failed"
}
