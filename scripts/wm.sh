#!/bin/bash
# Shared entry point for OmniWM, skhd and SketchyBar.
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:/Applications/OmniWM.app/Contents/MacOS:$HOME/Applications/OmniWM.app/Contents/MacOS:$PATH"
config=${XDG_CONFIG_HOME:-$HOME/.config}
backend=$(cat "$config/wm/backend")
action=${1:-}
[[ $# == 0 ]] || shift
case "$backend" in aerospace|omniwm) ;; *) echo "Unknown backend: $backend" >&2; exit 2 ;; esac
helper=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
if [[ "$action" == mode ]]; then
  exec python3 "$helper/wm-mode.py" "${1:-main}" "${2:-$$}"
fi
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
  tile|floating|fullscreen)
    exec python3 "$helper/wm-window.py" "$action" "$@" ;;
  reload)
    exec sketchybar --reload ;;
  pause)
    # Quit can discard a pending native Main event. A later callback may already
    # have published Main (status 3); that must not cancel this explicit quit.
    python3 "$helper/wm-mode.py" main "$$" || [[ $? == 3 ]]
    exec osascript -e 'tell application "OmniWM" to quit' ;;
  *) echo "Unsupported OmniWM action: $action" >&2; exit 2 ;;
esac
