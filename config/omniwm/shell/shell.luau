local ok, heights = pcall(require, "./bar-heights.local.luau")
return {
    theme = "native",
    leading = { "active-window", "workspaces", "wm-layout", "wm-mode" },
    center = {},
    trailing = { "volume", "bluetooth", "wifi", "battery-details", "clock" },
    priority = { "workspaces", "wm-mode", "wm-layout", "clock", "active-window", "battery-details", "wifi", "volume" },
    -- Add back the per-display inset OmniWM subtracts from gaps.outer.top.
    -- The bar already reserves any height extending below the menu bar.
    widgets = {
        ["wm-spacing"] = { placement = "belowBar" },
        ["active-window"] = { display = "icon_only" },
    },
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
    monitorBarOverrides = ok and heights or {},
}
