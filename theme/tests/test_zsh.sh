#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
HOME="$(mktemp -d)"; export HOME ROSEPINE_DRY_RUN=1
trap 'rm -rf "$HOME"' EXIT
mkdir -p "$HOME/.local/bin"
ln -s "$PWD/theme/bin/rosepine-switch" "$HOME/.local/bin/"
theme/bin/rosepine-switch lock light
rm "$HOME/.local/state/rose-pine/starship.toml"
PATH=/bin:/usr/bin zsh -efc '
  export BAT_THEME=Nord LG_CONFIG_FILE="$HOME/other.yml"
  export FZF_DEFAULT_OPTS="--reverse --height=40%"
  source stow/zsh/.zshrc.d/rosepine.zsh
  command -v rosepine-switch
  [[ "$BAT_THEME" == Nord ]]
  [[ "$LG_CONFIG_FILE" == "$HOME/other.yml,$HOME/.local/state/rose-pine/lazygit.yml" ]]
  [[ -s "$STARSHIP_CONFIG" ]]
  _rosepine_refresh
  _rosepine_refresh
  [[ "$FZF_DEFAULT_OPTS" == "--reverse --height=40% --color="* ]]
  [[ "$FZF_DEFAULT_OPTS" != *--color=*--color=* ]]
  [[ "$(rosepine-switch status)" == "dawn (locked)" ]]
'
rm "$HOME/.local/state/rose-pine/fzf.sh"
PATH=/bin:/usr/bin zsh -efc '
  source stow/zsh/.zshrc.d/rosepine.zsh
  [[ -s "$HOME/.local/state/rose-pine/fzf.sh" ]]
'
