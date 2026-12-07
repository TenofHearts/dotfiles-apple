function render(ctx)
    local mode = ctx.data.bar.style.keyboardMode == "paused" and "paused" or (ctx.data.vars and ctx.data.vars.mode) or "main"
    local label = mode:sub(1, 1):upper() .. mode:sub(2)
    local fill, color = "foreground/0.08", "secondaryForeground"
    local border
    if mode == "paused" then
        fill, color, border = "warning/0.22", "warning", "warning/0.6"
    elseif mode ~= "main" then
        fill, color, border = "accent/0.24", "foreground", "accent/0.6"
    end
    return ui.row{ center = true, h = 22, radius = 6, fill = fill, border = border, borderWidth = border and 1 or 0,
        ui.box{ w = 7, h = 1 },
        ui.text{ text = label, size = 12, weight = "semibold", color = color },
        ui.box{ w = 7, h = 1 },
    }
end
