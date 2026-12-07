function render(ctx)
    local labels = { dwindle = "Dwindle", niri = "Niri" }
    local label = labels[ctx.data.bar.layout]
    if not label then return ui.box{ w = 0, h = 0 } end
    return ui.row{ center = true, h = 22, radius = 6, fill = "foreground/0.08",
        ui.box{ w = 7, h = 1 },
        ui.text{ text = label, size = 12, weight = "semibold", color = "secondaryForeground" },
        ui.box{ w = 7, h = 1 },
    }
end
