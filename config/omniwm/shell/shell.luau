return {
    theme = "native",
    leading = { "app-menu", "workspaces", "wm-layout", "wm-mode" },
    center = {},
    trailing = { "control-center", "volume", "bluetooth", "wifi", "battery-details", "clock" },
    priority = { "workspaces", "wm-mode", "wm-layout", "clock", "app-menu", "control-center", "battery-details", "wifi", "volume" },
    workspaceBar = {
        position = "overlappingMenuBar",
        fullWidth = true,
        reserveLayoutSpace = true,
        height = 32,
    },
}
