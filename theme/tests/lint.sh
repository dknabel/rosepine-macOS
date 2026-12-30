#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
shellcheck --severity=warning -s bash bootstrap.sh theme/bin/rosepine-switch \
  theme/{lib,tests}/*.sh stow/firefox/.local/bin/install-firefox-theme \
  stow/sketchybar/.config/sketchybar/{sketchybarrc,items/*.sh,plugins/*.sh} \
  stow/borders/.config/borders/bordersrc stow/aerospace/.config/aerospace/quit-app.sh
zsh -n stow/zsh/.zshrc.d/rosepine.zsh
clang -Wall -Wextra -Werror -fsyntax-only stow/sketchybar/.config/sketchybar/helpers/popupwatch.c
