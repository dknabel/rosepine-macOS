#!/usr/bin/env bash
# Tests for the SketchyBar plugins, run against stubs on a restricted PATH.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
sb="$root/stow/sketchybar/.config/sketchybar"
plugins="$sb/plugins"
fail() { echo "FAIL: $*" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

[ -x "$sb/sketchybarrc" ] || fail "sketchybarrc missing or not executable"
for p in workspaces front_app clock battery wifi volume media github theme cheatsheet; do
  [ -x "$plugins/$p.sh" ] || fail "plugin $p.sh missing or not executable"
  [ -f "$sb/items/$p.sh" ] || fail "item $p.sh missing"
  bash -n "$plugins/$p.sh" || fail "syntax $p.sh"
  bash -n "$sb/items/$p.sh" || fail "syntax items/$p.sh"
done
bash -n "$sb/sketchybarrc" || fail "syntax sketchybarrc"
[ -x "$plugins/vitals.sh" ] && bash -n "$plugins/vitals.sh" || fail "plugin vitals.sh missing, not executable or bad syntax"

# Fixture colors (distinct from the real palette) so assertions prove sourcing.
export HOME="$tmp/home"
mkdir -p "$HOME/.local/state/rose-pine"
cat > "$HOME/.local/state/rose-pine/colors.sh" <<'C'
export RP_BASE=0xff000001 RP_SURFACE=0xff000002 RP_OVERLAY=0xff000003
export RP_MUTED=0xff000004 RP_SUBTLE=0xff000005 RP_TEXT=0xff000006
export RP_LOVE=0xff000007 RP_GOLD=0xff000008 RP_ROSE=0xff000009
export RP_PINE=0xff00000a RP_FOAM=0xff00000b RP_IRIS=0xff00000c
export RP_ON_ACCENT=0xff00000d RP_MARK_TEXT=0xff00000e
C

# Build a PATH holding only core tools plus the stubs for scenario $1.
# Scenarios: missing (no external commands), fail (all fail, print errors),
# nodata (the "nothing to show" outputs), data (healthy outputs).
build_bin() {
  local mode="$1" bin="$tmp/bin.$1" t
  rm -rf "$bin"; mkdir -p "$bin"
  for t in env bash sed grep awk cut tr head tail cat dirname basename wc sort rm; do
    ln -s "$(command -v "$t")" "$bin/$t"
  done
  cat > "$bin/sketchybar" <<'S'
#!/bin/sh
echo CALL >> "$SB_LOG"
for a in "$@"; do printf '%s\n' "$a" >> "$SB_LOG"; done
S
  chmod +x "$bin/sketchybar"
  stub() { # name, body
    printf '#!/bin/sh\n%s\n' "$2" > "$bin/$1"; chmod +x "$bin/$1"
  }
  stub date 'if [ "$1" = +%s ] && [ -n "$SAMPLE_TIME" ]; then echo "$SAMPLE_TIME"; else exec /bin/date "$@"; fi'
  case "$mode" in
    fail)
      for t in aerospace pmset networksetup ipconfig osascript nowplaying-cli gh ps sysctl vm_stat df route netstat; do
        stub "$t" 'echo "command not found: error: boom"; echo "error: boom" >&2; exit 1'
      done ;;
    nodata)
      stub aerospace 'exit 0'
      stub pmset 'echo "Now drawing from '"'"'AC Power'"'"'"'
      stub networksetup 'echo "You are not associated with an AirPort network."'
      stub ipconfig 'exit 0'
      stub osascript 'echo "missing value"'
      stub nowplaying-cli 'echo null; echo null'
      stub gh 'case "$1" in auth) exit 0;; esac; echo 0' ;;
    data)
      stub aerospace 'echo "$*" >> "$SB_LOG.aero"
        case "$*" in
          "list-workspaces --focused") echo 5 ;;
          "list-windows --all --format %{workspace}%{tab}%{app-name}")
            printf "2\\tGhostty\\n2\\tSafari\\n3\\tMystery\\nS\\tFinder\\nS\\tFinder\\n4\\tSlack\\n4\\tMail\\n4\\tCode\\n4\\tSafari\\n";;
          *) exit 1 ;;
        esac'
      stub pmset 'printf "%s\n" "Now drawing from '"'"'Battery Power'"'"'" " -InternalBattery-0 (id=1)	15%; discharging; 1:00 remaining"'
      stub ipconfig 'echo "    SSID : HomeNet"'
      stub networksetup 'echo "Current Wi-Fi Network: HomeNet"'
      stub osascript 'echo "42, false"'
      stub nowplaying-cli 'echo "A Very Long Song Title That Goes On And On Forever"; echo "Some Artist"'
      stub gh 'case "$1" in auth) exit 0;; esac; echo 7'
      stub sysctl 'case "$*" in *hw.ncpu*) echo 10;; *hw.memsize*) echo 17179869184;; esac'
      stub ps 'printf "%s\n" 50.0 150.0'
      stub vm_stat 'printf "%s\n" "Mach Virtual Memory Statistics: (page size of 16384 bytes)" "Pages active:    400000." "Pages wired down:    100000." "Pages occupied by compressor:    100000."'
      stub df 'printf "%s\n" "Filesystem 1K-blocks Used Available Capacity iused ifree %iused Mounted" "/dev/x 1000 500 500 91% 1 1 0% /System/Volumes/Data"'
      stub route 'echo "  interface: en0"'
      stub netstat 'echo "en0 1500 <Link#14> aa:bb:cc:dd:ee:ff 10 0 $NETBYTES 5 0 $((NETBYTES / 2)) 0"' ;;
  esac
}
for m in missing fail nodata data; do build_bin "$m"; done

# run <mode> <plugin> [VAR=val ...]; leaves recorded args in $log, sets rc.
run() {
  local mode="$1" plugin="$2"; shift 2
  log="$tmp/log.$mode.$plugin"; : > "$log"
  rc=0
  env -i HOME="$HOME" PATH="$tmp/bin.$mode" SB_LOG="$log" SKETCHYBAR_EXTRA_PATH=/nonexistent NAME="$plugin" "$@" \
    bash "$plugins/$plugin.sh" >"$tmp/out" 2>"$tmp/err" || rc=$?
}
has() { grep -qF -- "$1" "$log" || { echo "log was:"; cat "$log"; fail "expected '$1' ($CASE)"; }; }
hasnt() { ! grep -qF -- "$1" "$log" || { echo "log was:"; cat "$log"; fail "unexpected '$1' ($CASE)"; }; }

# 1. Every plugin exits 0 in every scenario; no error strings reach the bar.
for m in missing fail nodata data; do
  for p in workspaces front_app clock battery wifi volume media github theme vitals; do
    CASE="$m/$p"
    nm="$p"; [ "$p" = workspaces ] && nm=workspace.2
    run "$m" "$p" NAME="$nm" FOCUSED_WORKSPACE=2 INFO="Safari" SENDER=forced
    [ "$rc" = 0 ] || { cat "$tmp/err" >&2; fail "$CASE exited $rc"; }
    if grep -qiE 'command not found|error' "$log"; then cat "$log"; fail "$CASE passed error text to sketchybar"; fi
  done
done

# 2. Battery.
CASE=battery-nodata; run nodata battery;  has "drawing=off"
CASE=battery-missing; run missing battery; has "drawing=off"
CASE=battery-fail;    run fail battery;    has "drawing=off"
CASE=battery-nobatt-msg
run nodata battery  # pmset says nothing about a battery
has "drawing=off"
CASE=battery-low; run data battery
has "drawing=on"; has "15%"; has "icon.color=0xff000007"; hasnt "0xff00000b"

# 3. Media.
CASE=media-null;    run nodata media;  has "drawing=off"
CASE=media-missing; run missing media; has "drawing=off"
CASE=media-fail;    run fail media;    has "drawing=off"
CASE=media-data;    run data media
has "drawing=on"; has "Some Artist - "; has "label.color=0xff00000e"
# truncated to 40 chars max
lbl="$(grep -m1 '^label=' "$log")"; lbl="${lbl#label=}"
[ "${#lbl}" -gt 0 ] && [ "${#lbl}" -le 40 ] || fail "media label not 1..40 chars: '$lbl'"

# 4. GitHub.
CASE=gh-zero;    run nodata github;  has "drawing=off"
CASE=gh-missing; run missing github; has "drawing=off"
CASE=gh-fail;    run fail github;    has "drawing=off"
CASE=gh-data;    run data github;    has "drawing=on"; has "7"; has "0xff00000a"

# 5. Wifi, volume, clock, front_app produce sane output.
CASE=wifi-data; run data wifi; has "HomeNet"; has "icon.color=0xff00000c"
CASE=wifi-down; run nodata wifi; hasnt "HomeNet"; has "icon.color="
CASE=volume-data; run data volume; has "42"; has "icon.color=0xff000009"
CASE=clock; run data clock; has "label="
CASE=front_app; run data front_app INFO="Safari" SENDER=front_app_switched; has "Safari"

# 6. Workspaces: focused gets IRIS, others OVERLAY; empty unfocused hidden.
CASE=ws-batch
rm -f "$tmp/log.data.workspaces.aero"
run data workspaces FOCUSED_WORKSPACE=2 LC_ALL=en_US.UTF-8
[ "$(grep -c '^CALL$' "$log")" = 1 ] || fail 'expected one bar update'
[ "$(wc -l < "$log.aero")" -eq 1 ] || fail 'expected one window query'
[ "$(grep -c '^--set$' "$log")" = 11 ] || fail 'expected all workspace updates'
item() { awk -v item="workspace.$1" '$0=="--set" {getline; show=($0==item); next} show' "$log"; }
grep -q 'background.color=0xff00000c' <<< "$(item 2)"
grep -q 'icon.color=0xff00000d' <<< "$(item 2)"
grep -q 'label.color=0xff00000d' <<< "$(item 2)"
grep -q 'icon=2·2' <<< "$(item 2)"
grep -q 'label=:ghostty::safari:' <<< "$(item 2)"
grep -q 'background.color=0xff000003' <<< "$(item 3)"
grep -q ':default:' <<< "$(item 3)"
grep -qx 'label=:finder:' <<< "$(item S)"
grep -q 'icon=S·2' <<< "$(item S)"
grep -q 'icon=4·4' <<< "$(item 4)"
grep -Eq '^label=(:[a-z]+:){3}$' <<< "$(item 4)"
grep -q 'drawing=off' <<< "$(item 7)"
CASE=ws-sender-fallback
rm -f "$log.aero"
run data workspaces SENDER=front_app_switched
grep -q 'drawing=on' <<< "$(item 5)"
grep -q 'background.color=0xff00000c' <<< "$(item 5)"
[ "$(wc -l < "$log.aero")" -eq 2 ] || fail 'expected one focus and one window query'
for ev in aerospace_workspace_change front_app_switched space_windows_change; do
  grep -qE -- "--subscribe .*$ev" "$sb/items/workspaces.sh" || fail "workspaces item not subscribed to $ev"
done
! grep -q -- '--add event.*space_windows_change' "$sb"/sketchybarrc "$sb"/items/*.sh || fail "built-in event re-registered"

# 6b. Theme toggle: sun in dawn, moon in main, never a label.
sdir="$HOME/.local/state/rose-pine"
echo dawn > "$sdir/mode"; rm -f "$sdir/pin"
CASE=theme-dawn; run data theme; has $'icon=\xef\x86\x85'; has "label.drawing=off"
echo main > "$sdir/mode"
CASE=theme-main; run data theme; has $'icon=\xef\x86\x86'
rm -f "$sdir/mode" "$sdir/pin"
CASE=theme-nostate; run missing theme; has "label.drawing=off"
grep -q 'rosepine-switch.* toggle' "$sb/items/theme.sh" || fail "theme item click does not toggle"
grep -q -- '--subscribe theme system_woke' "$sb/items/theme.sh" || fail "theme item ignores wake"
grep -q 'system_woke' "$sb/plugins/theme.sh" || fail "theme plugin ignores wake"
grep -q 'aero_gap outer.left' "$sb/sketchybarrc" || fail "bar margin not derived from aerospace gaps"

# 6c. Vitals popup rows and clock hover events.
rm -f "$sdir/net.sample"
CASE=vitals-data; run data vitals NETBYTES=1000000 SAMPLE_TIME=1000
has "vitals.cpu"; has "CPU  20%"; has "MEM  57%"; has "DSK  91%"
has "icon.color=0xff000007"        # 91% disk is love
has "icon.color=0xff00000b"        # 20% cpu is foam
has "NET  ↓–  ↑–"                  # first sample has no baseline
CASE=vitals-net-rate; run data vitals NETBYTES=1409600 SAMPLE_TIME=1002; has "NET  ↓200K  ↑100K"
for m in missing fail nodata; do
  CASE="vitals-$m"; run "$m" vitals
  for r in cpu mem disk net; do has "vitals.$r"; done
  hasnt "drawing=on"
done
CASE=clock-hover; run data clock SENDER=mouse.entered; has "popup.drawing=on"
grep -qE -- '--subscribe clock mouse.entered$' "$sb/items/clock.sh" || fail "clock not subscribed to mouse.entered"
[ -f "$sb/helpers/popupwatch.c" ] || fail "popupwatch helper source missing"
grep -q 'popup.clock' "$sb/items/clock.sh" || fail "vitals rows not attached to the clock popup"

# 6d. Cheat sheet: parsed from the AeroSpace config, grouped, toggled by a marker.
cat > "$tmp/aerospace.toml" <<'T'
[mode.main.binding]
alt-h = 'focus left'
alt-j = 'focus down'
alt-k = 'focus up'
alt-l = 'focus right'
alt-f = 'fullscreen'
alt-1 = 'workspace 1'
alt-2 = 'workspace 2'
alt-3 = 'workspace 3'
alt-4 = 'workspace 4'
alt-5 = 'workspace 5'
alt-6 = 'workspace 6'
alt-7 = 'workspace 7'
alt-8 = 'workspace 8'
alt-9 = 'workspace 9'
alt-shift-semicolon = 'mode service'
[mode.service.binding]
esc = ['reload-config', 'mode main']
T
rm -f "$sdir/cheatsheet.open"
CASE=cheat-open; run data cheatsheet AEROSPACE_CONFIG="$tmp/aerospace.toml" SENDER=forced
[ "$rc" = 0 ] || fail "cheatsheet exited $rc"
hasnt "popup.keys"                               # no 'toggle' argument: nothing happens
log="$tmp/log.cheat"; : > "$log"
env -i HOME="$HOME" PATH="$tmp/bin.data" SB_LOG="$log" SKETCHYBAR_EXTRA_PATH=/nonexistent NAME=keys \
  AEROSPACE_CONFIG="$tmp/aerospace.toml" bash "$plugins/cheatsheet.sh" toggle
has "main mode"; has "service mode"
has "option-h/j/k/l"; has "focus left/down/up/right"
has "option-1…9"; has "workspace 1…9"
has "option-f "; has "fullscreen"; has "option-shift-;"; has "reload-config + mode main"
has "popup.drawing=on"
[ -f "$sdir/cheatsheet.open" ] || fail "cheatsheet marker not written"
: > "$log"
env -i HOME="$HOME" PATH="$tmp/bin.data" SB_LOG="$log" SKETCHYBAR_EXTRA_PATH=/nonexistent NAME=keys \
  AEROSPACE_CONFIG="$tmp/aerospace.toml" bash "$plugins/cheatsheet.sh" toggle
has "popup.drawing=off"; hasnt "cheatsheet.1"
[ ! -f "$sdir/cheatsheet.open" ] || fail "cheatsheet marker not cleared"
env -i HOME="$HOME" PATH="$tmp/bin.data" SB_LOG="$log" SKETCHYBAR_EXTRA_PATH=/nonexistent NAME=keys \
  AEROSPACE_CONFIG="$tmp/missing.toml" bash "$plugins/cheatsheet.sh" toggle || fail "missing config must exit 0"
grep -q 'cheatsheet.sh toggle' "$root/stow/aerospace/.config/aerospace/aerospace.toml" || fail "no aerospace hotkey for cheat sheet"

# 7. sketchybarrc sources colors, has fallback block, and references all items.
grep -q 'colors.sh' "$sb/sketchybarrc" || fail "sketchybarrc does not source colors.sh"
grep -q 'aerospace_workspace_change' "$sb/sketchybarrc" || fail "event not registered"
for p in workspaces front_app clock battery wifi volume media github theme cheatsheet; do
  grep -q "items/$p.sh" "$sb/sketchybarrc" || grep -q 'items/\*\.sh\|items/' "$sb/sketchybarrc" || fail "items not sourced"
done

# 8. PATH: sketchybarrc and env.sh export Homebrew dirs; every plugin sources env.sh.
want='export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"'
grep -qF "$want" "$sb/sketchybarrc" || fail "sketchybarrc lacks PATH export"
grep -q 'export PATH=.*/opt/homebrew/bin:/usr/local/bin' "$plugins/env.sh" || fail "env.sh lacks PATH export"
for p in workspaces front_app clock battery wifi volume media github theme cheatsheet; do
  grep -qF '. "${0%/*}/env.sh"' "$plugins/$p.sh" || fail "$p.sh does not source env.sh"
done
# Behavioral: a command living only in the extra PATH dir is found.
extra="$tmp/extra"; mkdir -p "$extra"
printf '#!/bin/sh\nprintf \"4\\tGhostty\\n\"\n' > "$extra/aerospace"; chmod +x "$extra/aerospace"
CASE=path-extra; log="$tmp/log.path"; : > "$log"
env -i HOME="$HOME" PATH="$tmp/bin.missing" SB_LOG="$log" SKETCHYBAR_EXTRA_PATH="$extra" \
  NAME=workspace.4 FOCUSED_WORKSPACE=1 bash "$plugins/workspaces.sh" || fail "path-extra exit"
has ":ghostty:"

# 9. Item order: explicit, right side clock, battery, wifi, volume.
order="$(grep -E '^for name in ' "$sb/sketchybarrc")"
[ "$order" = "for name in workspaces front_app media clock battery wifi volume github theme cheatsheet; do" ] \
  || fail "item order wrong: $order"
! grep -q 'items/\*' "$sb/sketchybarrc" || fail "alphabetical glob still used"

echo "sketchybar plugins ok"
