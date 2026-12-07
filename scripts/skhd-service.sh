#!/bin/bash
# Manage skhd independently of window managers and bootstrap.
set -euo pipefail
action=${1:-}
case "$action" in
  start|stop|restart) ;;
  *) echo "Usage: $0 start|stop|restart" >&2; exit 2 ;;
esac
if [[ $# != 1 ]]; then
  echo "Usage: $0 start|stop|restart" >&2
  exit 2
fi
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
if ! command -v skhd >/dev/null 2>&1; then
  echo 'Install skhd first: brew install asmvik/formulae/skhd' >&2
  exit 1
fi
if [[ "$action" != stop && ! -f "${XDG_CONFIG_HOME:-$HOME/.config}/skhd/skhdrc" ]]; then
  echo 'Link the configuration first: ./install.sh' >&2
  exit 1
fi
config=${XDG_CONFIG_HOME:-$HOME/.config}
# OmniWM uses native bindings and needs no event-tap daemon.
backend=""
if [[ -f "$config/wm/backend" ]]; then backend=$(cat "$config/wm/backend"); fi
if [[ "$action" != stop && "$backend" == omniwm ]]; then
  if pgrep -x skhd >/dev/null; then exec skhd --stop-service; fi
  exit 0
fi
if [[ "$action" != stop && -x "$config/wm/wm.sh" && $backend == aerospace ]]; then
  "$config/wm/wm.sh" mode main
fi
exec skhd "--${action}-service"
