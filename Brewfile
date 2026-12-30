unless ENV['ROSEPINE_MINIMAL'] == 'true'
  tap "nikitabobko/tap"
  tap "FelixKratz/formulae"
  cask "nikitabobko/tap/aerospace"
  cask "font-sketchybar-app-font"
  brew "felixkratz/formulae/sketchybar"
  brew "felixkratz/formulae/borders"
  brew "jq"
  brew "gh"
  brew "switchaudio-osx"
  brew "nowplaying-cli"
end

# Brew can't adopt an existing /Applications/Ghostty.app without sudo, so skip it if present.
cask "ghostty" unless File.exist?("/Applications/Ghostty.app")
cask "font-hack-nerd-font"

brew "stow"
brew "tmux"
brew "starship"
brew "bat"
brew "fzf"
brew "lazygit"
brew "git-delta"
