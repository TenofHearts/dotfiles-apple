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
    workspaceGroup = function(ctx, pills, cells, _, metrics)
        for index, cell in ipairs(cells) do
            local workspace = cell.workspace
            if not workspace.focused then
                local dropTarget = false
                for _, id in ipairs(ctx.data.bar.drag and ctx.data.bar.drag.workspaces or {}) do
                    if id == workspace.id then dropTarget = true; break end
                end
                local function spacer()
                    return ui.box{ w = metrics.vertical and 1 or 6, h = metrics.vertical and 6 or 1 }
                end
                local props = { key = workspace.id, center = true,
                    w = metrics.vertical and metrics.item or nil,
                    h = not metrics.vertical and metrics.item or nil,
                    radius = 6 * metrics.scale, hover = "foreground/0.08",
                    border = dropTarget and "accent" or nil, borderWidth = dropTarget and 1.5 or nil,
                    target = "workspace " .. workspace.id, menu = true, drop = true,
                    onClick = "switch-workspace " .. workspace.id,
                    spacer(),
                    ui.text{ text = workspace.name, size = 13 * metrics.scale,
                        weight = "semibold", color = "mutedForeground",
                        maxWidth = metrics.vertical and metrics.item - 12 or nil },
                    spacer(),
                }
                pills[index] = metrics.vertical and ui.column(props) or ui.row(props)
            end
        end
        if metrics.capsule and metrics.indicator ~= "pills" then
            pills.radius, pills.fill = 6 * metrics.scale, "foreground/0.06"
            pills[metrics.vertical and "w" or "h"], pills.pad = metrics.across, 2
        end
        return metrics.vertical and ui.column(pills) or ui.row(pills)
    end,
    workspacePill = function(pill, workspace)
        if workspace.focused then pill.fill = "foreground/0.15" end
    end,
})
