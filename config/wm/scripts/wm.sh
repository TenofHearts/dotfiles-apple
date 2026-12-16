#!/bin/bash
# Shared entry point for OmniWM, skhd and SketchyBar.
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:/Applications/OmniWM.app/Contents/MacOS:$HOME/Applications/OmniWM.app/Contents/MacOS:$PATH"
[[ $# == 1 ]] || { echo "Usage: $0 ACTION" >&2; exit 2; }
config=${XDG_CONFIG_HOME:-$HOME/.config}
backend=$(cat "$config/wm/backend")
action=$1
case "$backend" in aerospace|omniwm) ;; *) echo "Unknown backend: $backend" >&2; exit 2 ;; esac
helper=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
if [[ "$action" == sync-displays ]]; then exec lua "$helper/wm-config.lua" "$backend" --sync-displays; fi
if [[ "$action" == minimize ]]; then exec skhd -k 'cmd - m'; fi
if [[ "$action" == help ]]; then exec open "$config/$backend/help.html"; fi
if [[ "$backend" == aerospace ]]; then
  case "$action" in
    reload)
      lua "$helper/wm-config.lua" aerospace
      exec aerospace reload-config ;;
    *) echo "Unsupported AeroSpace action: $action" >&2; exit 2 ;;
  esac
fi
case "$action" in
  admit) exec omniwmctl rule apply --focused ;;
  profile) exec omniwmctl shell profile default ;;
  pause)
    exec osascript -e 'tell application "OmniWM" to quit' ;;
  *) echo "Unsupported OmniWM action: $action" >&2; exit 2 ;;
esac
