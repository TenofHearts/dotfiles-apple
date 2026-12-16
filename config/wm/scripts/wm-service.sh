#!/bin/bash
# Explicit lifecycle, following skhd-service.sh: installation starts no services.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin:/Applications/OmniWM.app/Contents/MacOS:$HOME/Applications/OmniWM.app/Contents/MacOS"
config=${XDG_CONFIG_HOME:-$HOME/.config}
action=${1:-}
case "$action" in
  start|stop|restart) [[ $# == 1 ]] || exit 2 ;;
  switch) [[ $# == 2 && ( "$2" == aerospace || "$2" == omniwm ) ]] || exit 2 ;;
  *) echo "Usage: $0 start|stop|restart|switch aerospace|omniwm" >&2; exit 2 ;;
esac
backend=$(cat "$config/wm/backend")
case "$backend" in aerospace|omniwm) ;; *) echo "Unknown backend: $backend" >&2; exit 2 ;; esac
app_name() { if [[ "$1" == aerospace ]]; then echo AeroSpace; else echo OmniWM; fi; }
stop() {
  local app i
  app=$(app_name "$1")
  # The SketchyBar listener exits when AeroSpace closes its subscription.
  pgrep -x "$app" >/dev/null || return 0
  osascript -e "tell application \"$app\" to quit"
  for ((i=0; i<50; i++)); do
    pgrep -x "$app" >/dev/null || return 0
    sleep 0.1
  done
  echo "$app did not quit; refusing to start a competing manager." >&2
  return 1
}
prepare() {
  local app runtime
  app=$(app_name "$1")
  if [[ ! -d "/Applications/$app.app" && ! -d "$HOME/Applications/$app.app" ]]; then
    echo "Install $app first with Homebrew or in /Applications." >&2; return 1
  fi
  if [[ "$1" == aerospace ]]; then runtime=aerospace.toml; else runtime=settings.luau; fi
  lua "$ROOT/config/wm/scripts/wm-config.lua" "$1"
  if [[ ! -f "$config/$1/$runtime" ]]; then
    echo 'Link the configuration first: ./install.sh' >&2; return 1
  fi
}
# Stage beside the installed link so replacement is a single rename.
select_backend() (
  local stage
  stage=$(mktemp -d "$config/wm/.switch.XXXXXX") || return
  trap 'rm -f "$stage/backend"; rmdir "$stage"' EXIT
  ln -s "$ROOT/config/wm/$1" "$stage/backend" || return
  mv -f "$stage/backend" "$config/wm/backend"
)
# A switch invokes launch in a conditional, where Bash disables errexit.
launch() {
  if [[ "$1" == omniwm ]]; then
    lua "$ROOT/config/wm/scripts/wm-config.lua" omniwm --sync-displays || echo 'Keeping cached bar heights' >&2
    "$ROOT/scripts/skhd-service.sh" sync || return
    if pgrep -x sketchybar >/dev/null; then brew services stop sketchybar || return; fi
  fi
  open -a "$(app_name "$1")" || return
  if [[ "$1" == aerospace ]]; then
    if pgrep -x sketchybar >/dev/null; then sketchybar --reload || return
    else brew services start sketchybar || return; fi
    "$ROOT/scripts/skhd-service.sh" sync || return
  fi
}
start() {
  local other=aerospace
  [[ "$backend" != aerospace ]] || other=omniwm
  prepare "$backend"
  if [[ "$action" == restart ]]; then stop "$backend"; fi
  stop "$other"
  launch "$backend"
}
switch_backend() {
  local target=$1
  if [[ "$target" == "$backend" ]]; then start; return; fi
  if [[ -L "$config" || -L "$config/wm" || ! -L "$config/wm/backend" ||
        ! "$config/wm/backend" -ef "$ROOT/config/wm/$backend" ]]; then
    echo "Refusing to replace an unmanaged backend. Review $config/wm/backend." >&2
    return 1
  fi
  [[ -f "$ROOT/config/wm/$target" ]] || { echo "Missing backend: $target" >&2; return 1; }
  prepare "$target"
  stop "$backend"
  if ! select_backend "$target"; then
    echo "Cannot save selection. Restarting $backend." >&2
    launch "$backend"
    return 1
  fi
  if ! launch "$target"; then
    echo "Failed to start $target. Restoring $backend." >&2
    stop "$target"
    select_backend "$backend"
    launch "$backend"
    return 1
  fi
  echo "Selected $target. Complete its macOS permissions if prompted."
}
case "$action" in
  start|restart) start ;;
  stop) stop "$backend" ;;
  switch) switch_backend "$2" ;;
esac
