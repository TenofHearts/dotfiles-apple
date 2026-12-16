#!/bin/bash
# Keep skhd in sync with the selected manager, or control it independently.
set -euo pipefail
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
config=${XDG_CONFIG_HOME:-$HOME/.config}
action=${1:-}
if [[ $# != 1 || ! "$action" =~ ^(start|stop|restart|sync)$ ]]; then
  echo "Usage: $0 start|stop|restart|sync" >&2
  exit 2
fi
if ! command -v skhd >/dev/null 2>&1; then
  [[ "$action" == sync ]] && exit 0
  echo 'Install skhd first: brew install asmvik/formulae/skhd' >&2
  exit 1
fi
if [[ "$action" == stop ]]; then exec skhd --stop-service; fi
if [[ -f "$config/wm/backend" && "$(cat "$config/wm/backend")" == omniwm ]]; then
  # OmniWM owns its bindings.
  if pgrep -x skhd >/dev/null; then exec skhd --stop-service; fi
  exit 0
fi
if [[ ! -f "$config/skhd/skhdrc" || ( -L "$config/skhd/wm" && ! -f "$config/skhd/wm" ) ]]; then
  echo 'Check shortcut links: ./install.sh --only skhd' >&2
  exit 1
fi
if [[ "$action" == sync ]]; then
  if pgrep -x skhd >/dev/null; then exec skhd --reload; fi
  action=start
fi
exec skhd "--${action}-service"
