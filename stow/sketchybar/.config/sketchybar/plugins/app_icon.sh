#!/usr/bin/env bash
# Sourced helper: app_icon "<App Name>" sets icon to a sketchybar-app-font ligature
# such as ":safari:". Unknown apps get ":default:". This is a small map of
# common apps only; add more cases as needed (see the font's icon_map).
# shellcheck disable=SC2034 # icon is read by the caller
app_icon() {
  case "$1" in
    Ghostty) icon=":ghostty:" ;;
    Safari) icon=":safari:" ;;
    Arc) icon=":arc:" ;;
    "Google Chrome") icon=":google_chrome:" ;;
    Firefox) icon=":firefox:" ;;
    Finder) icon=":finder:" ;;
    Messages) icon=":messages:" ;;
    Mail) icon=":mail:" ;;
    Slack) icon=":slack:" ;;
    Discord) icon=":discord:" ;;
    Spotify) icon=":spotify:" ;;
    Music) icon=":music:" ;;
    Code) icon=":code:" ;;
    Notes) icon=":notes:" ;;
    Calendar) icon=":calendar:" ;;
    *) icon=":default:" ;;
  esac
}
