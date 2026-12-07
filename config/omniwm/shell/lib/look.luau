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
    workspacePill = function(pill, workspace)
        if workspace.focused then pill.fill = "foreground/0.15" end
    end,
})
