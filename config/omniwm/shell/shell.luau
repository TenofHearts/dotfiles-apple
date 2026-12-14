return {
    theme = "native",
    leading = { "app-menu", "workspaces", "wm-layout", "wm-mode" },
    center = {},
    trailing = { "control-center", "volume", "bluetooth", "wifi", "battery-details", "clock" },
    priority = { "workspaces", "wm-mode", "wm-layout", "clock", "app-menu", "control-center", "battery-details", "wifi", "volume" },
    -- Add back the per-display inset OmniWM subtracts from gaps.outer.top.
    -- The bar already reserves any height extending below the menu bar.
    widgets = { ["wm-spacing"] = { placement = "belowBar" } },
    island = {
        root = "wm-spacing",
        displays = "all",
        room = {
            setting = "placement",
            variants = {
                belowBar = { top = { mode = "add", clear = "menuBar" } },
            },
        },
    },
    workspaceBar = {
        position = "overlappingMenuBar",
        fullWidth = true,
        reserveLayoutSpace = true,
        height = 32,
    },
}
