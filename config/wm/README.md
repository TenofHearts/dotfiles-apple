# Window manager configuration

This directory records the choice between [AeroSpace](../aerospace/) and [OmniWM](../omniwm/) for the macOS desktop. Shared defaults live in the backend directories; monitor settings are local to each machine. See the [main README](../../README.md#usage) for setup and switching.

OmniWM's native keyboard modes require macOS Input Monitoring permission. See the [shortcut sheet](../omniwm/help.html).

OmniWM uses OmniBar with stock widgets and two small layout/mode badges. AeroSpace uses SketchyBar and skhd; its top gaps follow measured bar clearance per display. `wm-service.sh switch` manages the matching bar. OmniWM seeds GUI-editable `settings.luau` once; `lua scripts/wm-config.lua omniwm --rebuild` resets it from shared/local settings.
