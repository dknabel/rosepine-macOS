# macOS Rose Pine rice

Rose Pine (main at night, Dawn by day) across Ghostty, tmux, Starship, SketchyBar,
AeroSpace + JankyBorders and the system appearance. SIP stays on.

## Installed
Brewfile apps, stow packages (`stow/*` linked into `$HOME`), the `rosepine-switch`
script (`~/.local/bin`), a zsh hook (`~/.zshrc.d/*.zsh`, sourced via a marked block
appended to `~/.zshrc`) and, for `--auto` installs, a launchd agent `com.user.rosepine`.

## Install
Install Homebrew and the Xcode Command Line Tools first. The switch uses the macOS
`/usr/bin/lockf` command with file descriptor support. Open a new zsh session after installation
to pick up `~/.local/bin` and the theme hook.

    ./bootstrap.sh --dry-run  # preview links and check conflicts (requires GNU Stow)
    ./bootstrap.sh --minimal  # terminal tools, shell hook and theme switch only
    ./bootstrap.sh --firefox  # full installation plus default Firefox profile integration

Choose a mode. These flags work with the options above.


    ./bootstrap.sh --auto     # default: Rose Pine at night, Dawn by day (follows the sun)
    ./bootstrap.sh --dark     # always Rose Pine (main)
    ./bootstrap.sh --light    # always Rose Pine Dawn

Run the installer again with a different mode to switch versions. Repeat `--minimal` on
terminal-only installs. It skips desktop packages and service startup, and leaves any
previously installed desktop configuration in place. All modes change macOS appearance.

The installer checks the shell hook, launch agent path and requested Firefox profile,
then previews the Stow links before running the Brewfile. On a fresh Mac it may install
Stow first. A dry run never installs packages. Resolve any conflicts before retrying.
The installer saves an existing `.zshrc` under `~/.local/state/rose-pine/zshrc.*` before
editing it. It checks the links and generated files and fails if it cannot load the
requested schedule. A later failure can leave earlier steps in place. Fix the reported
problem and rerun with the same flags.


`--dark` and `--light` skip the launchd schedule (and remove it if a previous `--auto` install left one), hide the
sun/moon item from the bar, and make `rosepine-switch auto|toggle|dawn|main` refuse with a pointer back to `bootstrap.sh`.

If `brew bundle` fails naming an untrusted tap, run the trust command brew prints
for it (e.g. for nikitabobko/tap), then re-run `./bootstrap.sh`.

## Uninstall

    ./bootstrap.sh --uninstall --dry-run
    ./bootstrap.sh --uninstall

This removes links owned by this checkout, the marked zsh block, the scheduled agent
and the Firefox integration recorded by `--firefox`. It preserves installed packages,
running services, macOS appearance, theme state, saved coordinates and backups.
If you started SketchyBar solely for this setup, stop it with `brew services stop sketchybar`.
Remove any manual Git include or Firefox homepage preference separately.

## Things to know
- The first install flips the system appearance immediately (to light for `--light`, or during the day for `--auto`).
- Hide the macOS menu bar in System Settings when using SketchyBar.
- The default [AeroSpace monitor gaps](https://nikitabobko.github.io/AeroSpace/guide#default-config)
  reserve 20 points on a built-in screen with a 32-point notch and 52 points on external
  displays. For an unnotched laptop, set `outer.top = 52` in `aerospace.toml`. For a
  different screen name, check `aerospace list-monitors` and edit the monitor pattern.
- [SketchyBar](https://felixkratz.github.io/SketchyBar/config/bar) derives separate regular
  and notch heights from the final default and the `"built-in"` gap on the same line.
  The default height is 36 points for each. Media and GitHub appear only on displays
  at least 1440 points wide. Run `aerospace reload-config` and `sketchybar --reload`
  after changing gaps or connecting displays to recalculate placement.
- Moving the repo: first run `stow -D -d stow -t ~ <packages>` from the old location,
  then re-run `./bootstrap.sh`. `rosepine-switch` reads the Starship base from the repo copy.

## Firefox start page
Stowed to `~/.config/startpage/index.html` (live clock; follows the current theme via `~/.local/state/rose-pine/startpage.css`, rendered by `rosepine-switch`, so sunrise/sunset and the manual toggle apply; an open tab updates within 30s).
Set Firefox Settings > Home > Homepage to `file:///Users/<you>/.config/startpage/index.html`.
Append `?theme=dawn` or `?theme=main` to force a palette. Edit the link list in the file.
Firefox's New Tab page ignores this; use a new-tab-override extension if you want it there.

## Firefox theme
The full installation links the Firefox theme source into `~/.config/firefox-theme`.
Changing a profile is optional. Start Firefox once to create a profile and quit it before
using `./bootstrap.sh --firefox`, or run the standalone helper after a full installation.

    install-firefox-theme --dry-run [profile-dir]
    install-firefox-theme [profile-dir]
    install-firefox-theme --backup [profile-dir]
    install-firefox-theme --uninstall [profile-dir]

Omit the directory to use the first installation default under `Profiles/` in
`profiles.ini`. Specify the directory explicitly if you use multiple Firefox installations.
The helper checks all destinations before linking `user.js`, `chrome/userChrome.css`,
`chrome/userContent.css` and `chrome/colors.css`. It refuses conflicts unless you pass
`--backup`, also available with `./bootstrap.sh --firefox --backup`. That moves the original
files into the profile's `.rosepine-backup` directory. The saved settings are inactive while
the links are installed. Uninstall restores saved files where the links are still owned.
For manually linked profiles, run the helper's uninstall command before removing this project.

Restart Firefox and select System theme (auto) to follow the appearance setting.

## Diagnostics and repair

    rosepine-switch status --verbose
    rosepine-switch doctor
    rosepine-switch refresh

`doctor` checks generated files, Stow links, core tools, the automatic schedule and
applicable desktop processes and Firefox links. It exits nonzero when a check fails.
`refresh` regenerates the current theme and reloads applications while respecting a fixed
mode or active override. Use it after editing a palette or the Starship base.
Scheduled checks compare checksums for all generated files and repair missing or changed
outputs. Keep customizations in the source files. Concurrent switches wait up to 30 seconds.

## Modes
This section applies to `--auto` installs; `--dark` and `--light` stay on one palette.

Automatic: checked every 15 minutes, at login and on wake from sleep. Without a location, dawn is 07:00-18:59
and main otherwise. With a location it follows sunrise and sunset:

    rosepine-switch location 40.7128 -74.0060     # latitude longitude (written to ~/.config/rose-pine/location)

Polar latitudes or an invalid location fall back to the fixed hours (`mode_for_hour` in `theme/lib/render.sh`).

Override by hand (holds until the automatic mode next changes):

    rosepine-switch toggle      # flip dawn/main; also bound to a click on the sun/moon item in the bar
    rosepine-switch dawn        # or: main
    rosepine-switch auto        # drop the override and re-apply the schedule
    rosepine-switch status      # e.g. "main (pinned)"

## Bar extras
- Sun/moon item (right side, `--auto` installs only): click to toggle (the override holds until the next sunrise/sunset).
- Hover the clock for CPU, memory, disk and network gauges.
- Workspace pills show up to three distinct app icons per workspace. One controller updates all pills per event. The number gains a window count (e.g. `3·2`) once it holds more than one window.
- Keybinding cheat sheet: `option-shift-/` (or click the keyboard icon). It is built from your live
  `aerospace.toml`, so new bindings show up automatically; any app switch closes it.

## Keybindings
Hyprland-style, with option as the modifier. The cheat sheet has the full live list; the main ones:

| Keys | Action |
| --- | --- |
| `option-q` / `option-e` / `option-r` | new terminal / file manager / Spotlight |
| `option-c` / `option-shift-m` | close window / quit app |
| `option-v` / `option-j` / `option-comma` / `option-f` | floating / split / accordion / fullscreen |
| `option-ctrl-arrows` | focus (plain option-arrows stay word-jump in text fields) |
| `option-ctrl-shift-arrows` | move window |
| `option-1..9`, `option-0` | workspaces 1-10 |
| `option-s` | scratchpad workspace S |
| `option-shift-<n>` / `option-shift-s` | send window to workspace / scratchpad |

## CLI tool themes
`rosepine-switch` also renders `fzf.sh`, `lazygit.yml` and `delta.gitconfig` into
`~/.local/state/rose-pine/`. The zsh hook retains existing fzf options, appends the theme to the lazygit configuration and defaults `BAT_THEME` to `ansi`
(bat and delta take their syntax colors from the Ghostty palette). For delta, add this to your gitconfig:

    [include]
        path = ~/.local/state/rose-pine/delta.gitconfig

## Permissions
- `gh auth login`
- AeroSpace: Accessibility
- System Events Automation prompt on the first appearance flip

## Troubleshooting
- Ghostty theme names: `ghostty +list-themes | grep -i rose` (expects `Rose Pine` and the stowed `Rose Pine Dawn Legible`)
- AeroSpace config errors: `aerospace reload-config`
- borders not starting: check PATH (Homebrew `/opt/homebrew/bin`) for the launching shell
- Switch log: `~/.local/state/rose-pine/switch.log`

## Tests

The macOS suite uses temporary home directories and real Stow, with service startup,
Homebrew installation and appearance changes isolated. It requires the Command Line
Tools, Python 3.11 or newer, Node.js, GNU Stow and jq. For older Python versions,
install `theme/tests/requirements.txt` in your active virtual environment.

    brew install python node stow jq shellcheck
    /bin/bash theme/tests/lint.sh
    /bin/bash theme/tests/run.sh

GitHub Actions runs both commands on macOS for pushes and pull requests.
The display tests use simulated layouts. Check bar spacing on your own screens after
reloading the configuration.
