-- The island reserves layout space only. OmniBar draws the visible bar.
function render()
    return ui.box{ w = 0, h = 0 }
end
