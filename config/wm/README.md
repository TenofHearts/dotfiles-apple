# Window manager configuration

This directory records the choice between [AeroSpace](../aerospace/) and [OmniWM](../omniwm/) for the macOS desktop. Shared defaults live in the backend directories. Monitor settings are local to each machine. See the [main README](../../README.md#usage) for setup and switching.

OmniWM's native keyboard modes require macOS Input Monitoring permission. See the [shortcut sheet](../omniwm/help.html).

The service script switches the `wm/backend` symlink under `${XDG_CONFIG_HOME:-$HOME/.config}`. It calls `scripts/skhd-service.sh sync` to start or reload skhd for AeroSpace and stop it for OmniWM. The `skhd/wm` include always points at AeroSpace shortcuts. The installer also uses this configuration root for AeroSpace, OmniWM, skhd and SketchyBar.

The shared macOS display probe and bar sizing logic live in [scripts/](scripts/). Run `"${XDG_CONFIG_HOME:-$HOME/.config}/wm/wm.sh" sync-displays` to refresh the selected backend.
