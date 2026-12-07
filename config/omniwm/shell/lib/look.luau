return require("./skin")({
    capsules = true,
    commandPalettePanel = function(_, props)
        props.radius, props.material, props.center = 28, "glass", false
        return ui.column(props)
    end,
    workspaceMarker = function(_, workspace, _, metrics)
        return ui.stack{ w = 16 * metrics.scale, h = metrics.icon,
            ui.text{ text = workspace.name, size = 13 * metrics.scale, weight = "semibold",
                color = workspace.focused and "foreground" or "mutedForeground" },
        }
    end,
    workspaceGroup = function(_, pills, _, _, metrics)
        if metrics.vertical then return nil end
        if metrics.capsule and metrics.indicator ~= "pills" then
            pills.radius, pills.fill = 6 * metrics.scale, "foreground/0.06"
            pills.h, pills.pad = metrics.across, 2
        end
        return ui.row{ ui.box{ w = 8, h = 1 }, ui.row(pills) }
    end,
    workspacePill = function(pill, workspace)
        if workspace.focused then pill.fill = "foreground/0.15" end
    end,
})
