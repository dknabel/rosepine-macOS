#!/usr/bin/env bash
# Re-runnable installer. Usage: ./bootstrap.sh [--auto|--dark|--light]
#   --auto  switch Rose Pine dark/light with the sun (default)
#   --dark  always Rose Pine (main)
#   --light always Rose Pine Dawn
#   --dry-run    preview changes without installing or removing anything
#   --minimal    terminal packages only, without desktop services
#   --firefox    also link files into the default Firefox profile
#   --backup     save conflicting Firefox files before linking
#   --uninstall  remove managed links, agent and zsh hook
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHCTL="${LAUNCHCTL:-launchctl}"
LABEL="com.user.rosepine"
VERSION="auto"
DRY=false MINIMAL=false FIREFOX=false BACKUP=false UNINSTALL=false
STATE="$HOME/.local/state/rose-pine"
FF="$REPO_DIR/stow/firefox/.local/bin/install-firefox-theme"

parse_args() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --auto|--dark|--light) VERSION="${1#--}" ;;
      --dry-run) DRY=true ;;
      --minimal) MINIMAL=true ;;
      --firefox) FIREFOX=true ;;
      --backup) BACKUP=true ;;
      --uninstall) UNINSTALL=true ;;
      -h|--help) sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
      *) echo "error: unknown option: $1 (use --auto, --dark or --light)" >&2; exit 2 ;;
    esac
    shift
  done
}

check_prereqs() {
  [ "$(uname -s)" = "Darwin" ] || { echo "error: macOS required" >&2; exit 1; }
  command -v brew >/dev/null 2>&1 || { echo "error: Homebrew not found (https://brew.sh)" >&2; exit 1; }
  # The clock popup's pointer watcher is compiled on first use. /usr/bin/clang
  # is only a shim until the Command Line Tools are installed.
  { command -v clang >/dev/null 2>&1 && xcode-select -p >/dev/null 2>&1; } ||
    { echo "error: clang not found; run: xcode-select --install" >&2; exit 1; }
}

stow_packages() {
  local packages=(ghostty starship theme tmux zsh)
  if ! $MINIMAL || $UNINSTALL; then packages+=(aerospace borders firefox sketchybar); fi
  stow -d "$REPO_DIR/stow" -t "$HOME" --no-folding "$@" "${packages[@]}"
}

check_hook() {
  local rc="$HOME/.zshrc"
  [ -f "$rc" ] || return 0
  awk '/^# >>> rose-pine rice >>>$/ {if (seen++ || inside) exit 1; inside=1}
       /^# <<< rose-pine rice <<<$/ {if (!inside) exit 1; inside=0}
       END {if (inside) exit 1}' "$rc" ||
    { echo 'error: incomplete or duplicate Rose Pine markers in .zshrc' >&2; exit 1; }
}

backup_rc() {
  [ -f "$HOME/.zshrc" ] || return 0
  mkdir -p "$STATE"
  local copy
  copy="$(mktemp "$STATE/zshrc.XXXXXX")"
  cat "$HOME/.zshrc" > "$copy"
  echo "Saved .zshrc to $copy"
}

remove_hook() {
  local rc="$HOME/.zshrc" tmp
  if [ -f "$rc" ] && grep -qxF '# >>> rose-pine rice >>>' "$rc"; then
    backup_rc
    tmp="$(mktemp "$STATE/hook.XXXXXX")"
    /usr/bin/perl -0777 -pe 's/^# >>> rose-pine rice >>>\n.*?^# <<< rose-pine rice <<<(?:\n|\z)//ms' "$rc" > "$tmp"
    cat "$tmp" > "$rc"
    rm -f "$tmp"
  fi
}

install_zshrc_hook() {
  local rc="$HOME/.zshrc"
  if [ -f "$rc" ] && grep -qxF '# >>> rose-pine rice >>>' "$rc"; then return 0; fi
  backup_rc
  cat >> "$rc" <<'BLOCK'

# >>> rose-pine rice >>>
for f in "$HOME"/.zshrc.d/*.zsh; do
  [ -r "$f" ] && source "$f"
done
unset f
# <<< rose-pine rice <<<
BLOCK
}

install_launchd_agent() {
  local src="$REPO_DIR/launchd/$LABEL.plist"
  local dest_dir="$HOME/Library/LaunchAgents"
  local dest="$dest_dir/$LABEL.plist"
  local content esc
  mkdir -p "$dest_dir" "$HOME/.local/state/rose-pine"
  shopt -u patsub_replacement 2>/dev/null || true  # bash 5.2: keep & literal
  # XML-escape HOME (& first), then substitute without sed.
  esc="$HOME"
  esc="${esc//&/&amp;}"; esc="${esc//</&lt;}"; esc="${esc//>/&gt;}"
  esc="${esc//\"/&quot;}"; esc="${esc//\'/&apos;}"
  content="$(cat "$src")"
  printf '%s\n' "${content//__HOME__/$esc}" > "$dest"
  "$LAUNCHCTL" bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
  if ! "$LAUNCHCTL" bootstrap "gui/$(id -u)" "$dest"; then
    sleep "${LAUNCHD_RETRY_SLEEP:-2}"
    if ! "$LAUNCHCTL" bootstrap "gui/$(id -u)" "$dest"; then
      echo "error: launchctl bootstrap failed for $LABEL; schedule not loaded. Retry manually:" >&2
      echo "  launchctl bootstrap gui/$(id -u) \"$dest\"" >&2
      return 1
    fi
  fi
  return 0
}

remove_launchd_agent() { # fixed-mode installs need no schedule
  "$LAUNCHCTL" bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
  rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
}

start_services() {
  brew services start sketchybar
  open -a AeroSpace
}

print_reminders() {
  cat <<'MSG'

Done. Remaining manual steps:
  - Run: gh auth login
  - Grant AeroSpace Accessibility (System Settings > Privacy & Security > Accessibility)
  - Accept the System Events Automation prompt the first time the appearance flips
  - If borders or ghostty theme names misbehave, see README.md Troubleshooting
MSG
}

firefox_files() {
  if $BACKUP; then "$FF" --backup "$@"; else "$FF" "$@"; fi
}

uninstall() {
  echo 'Removing managed Stow links, zsh hook, launch agent and Firefox integration'
  stow_packages -n -D -v
  local profile=""
  if [ -f "$STATE/firefox-profile" ]; then
    read -r profile < "$STATE/firefox-profile"
    if [ -d "$profile" ]; then "$FF" --uninstall --dry-run "$profile"; fi
  elif $FIREFOX; then
    "$FF" --uninstall --dry-run
  fi
  if $DRY; then return; fi
  if [ -n "$profile" ]; then
    if [ -d "$profile" ]; then "$FF" --uninstall "$profile"; fi
    rm -f "$STATE/firefox-profile"
  elif $FIREFOX; then "$FF" --uninstall
  fi
  if [ -f "$HOME/Library/LaunchAgents/$LABEL.plist" ]; then remove_launchd_agent; fi
  remove_hook
  stow_packages -D
  echo 'Removed configuration. Kept packages, running apps, preferences, backups and generated state.'
}

main() {
  parse_args "$@"
  cd "$REPO_DIR"
  check_hook
  local plist="$HOME/Library/LaunchAgents/$LABEL.plist"
  if [ -L "$plist" ] || { [ -f "$plist" ] && ! grep -q '/.local/bin/rosepine-switch' "$plist"; }; then
    echo "error: unmanaged launch agent at $plist" >&2; exit 1
  fi
  if $UNINSTALL; then uninstall; return; fi
  if $MINIMAL && $FIREFOX; then echo 'error: --firefox requires a full install' >&2; exit 2; fi
  check_prereqs
  echo "Checking install (mode=$VERSION, minimal=$MINIMAL, firefox=$FIREFOX)"
  if $FIREFOX; then firefox_files --dry-run; fi
  if ! command -v stow >/dev/null; then
    if $DRY; then echo 'Install stow to preview link conflicts' >&2; exit 1; fi
    brew install stow
  fi
  stow_packages -n -v
  if $DRY; then
    echo 'Would install Brewfile packages, link configuration, update .zshrc and apply the selected schedule and theme.'
    return
  fi
  ROSEPINE_MINIMAL="$MINIMAL" brew bundle --file Brewfile
  stow_packages
  install_zshrc_hook
  mkdir -p "$STATE"
  local sw="$HOME/.local/bin/rosepine-switch"
  "$sw" lock "$VERSION"
  if $MINIMAL; then echo minimal; else echo full; fi > "$STATE/install-kind"
  "$sw" verify
  if $FIREFOX; then
    firefox_files --record
  fi
  if [ "$VERSION" = auto ]; then install_launchd_agent; else remove_launchd_agent; fi
  if ! $MINIMAL; then start_services; print_reminders; else echo 'Terminal theme installed.'; fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then main "$@"; fi
