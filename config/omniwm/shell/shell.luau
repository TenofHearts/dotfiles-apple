return {
    theme = "native",
    leading = { "workspaces", "active-window", "wm-layout", "wm-mode" },
    center = {},
    trailing = { "volume", "bluetooth", "wifi", "battery-details", "clock" },
    priority = { "workspaces", "wm-mode", "wm-layout", "clock", "battery-details", "wifi", "volume", "active-window" },
    workspaceBar = {
        position = "overlappingMenuBar",
        fullWidth = true,
        reserveLayoutSpace = true,
        height = 32,
    },
}
