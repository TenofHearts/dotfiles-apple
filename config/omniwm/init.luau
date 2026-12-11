-- OmniWM Flex shortcuts. Left Option is the modifier received after Karabiner.
local wm = omniwm
local bind = wm.keymap.set
local cmd = wm.cmd
local command = wm.keymap.mode("command")
local move = wm.keymap.mode("move")
local adjust = wm.keymap.mode("adjust")
local admin = wm.keymap.mode("admin")
local main = cmd.exitKeyboardMode()

local function helper(...)
    return { "/bin/sh", "-c", 'exec "${XDG_CONFIG_HOME:-$HOME/.config}/wm/wm.sh" "$@"', "wm.sh", ... }
end

local activeMode = "normal"
wm.on("keybinds.submap", function(event)
    activeMode = event.name
    wm.dispatch("shell", "set", "mode", activeMode == "normal" and "main" or activeMode)
end)
wm.on("config.reloaded", function()
    -- A fresh Flex generation has no active named mode, including after a crash.
    activeMode = "normal"
    wm.dispatch("shell", "set", "mode", "main")
end)

bind("Left Option+Shift+Semicolon", function()
    wm.dispatch(activeMode == "command" and main or command)
end)
bind("Left Option+Escape", main)
bind("Left Option+Shift+Escape", main)
for _, mode in ipairs({ "command", "move", "adjust", "admin" }) do
    -- Unmodified Escape is built into named modes and cannot be rebound.
    bind("Return", main, { mode = mode })
end

bind("M", move, { mode = "command" })
bind("R", adjust, { mode = "command" })
bind("A", admin, { mode = "command" })
bind("Shift+Slash", function()
    wm.dispatch(main)
    wm.launch(helper("help"))
end, { mode = "command" })

for _, row in ipairs({ { "H", "left" }, { "J", "down" }, { "K", "up" }, { "L", "right" } }) do
    local key, direction = row[1], row[2]
    bind("Left Option+" .. key, cmd.focus(direction), { repeatWhileHeld = true })
    bind(key, cmd.move(direction), { mode = "move", repeatWhileHeld = true })
end
for number = 1, 9 do
    local name = tostring(number)
    bind("Left Option+" .. name, function()
        wm.dispatch("workspace", "focus-name", name)
    end)
    bind(name, function()
        wm.dispatch(cmd.moveToWorkspace(name))
        wm.dispatch("workspace", "focus-name", name)
    end, { mode = "move" })
end

local minimize = wm.act.launch(helper("minimize"))
bind("Left Option+M", minimize)
bind("Left Option+Q", cmd.closeFocusedWindow())
-- Bound here instead of settings.windowSwitcher.optionTab so appRules passThrough can yield Option+Tab.
bind("Option+Tab", cmd.windowSwitcher("next", "visible-workspaces"))
bind("Option+Shift+Tab", cmd.windowSwitcher("previous", "visible-workspaces"))
local settings = require("./settings")
if settings.quakeTerminal and settings.quakeTerminal.enabled then
    bind("Left Option+Grave", function()
        if activeMode == "normal" then wm.dispatch(cmd.toggleQuakeTerminal()) end
    end)
end

local edgeGaps = not settings.niri or settings.niri.edgeGaps ~= false
local percentages = { 25, 33, 50, 100 }

local function rowWithId(rows, id)
    for _, row in ipairs(rows or {}) do
        if row.id == id then return row end
    end
    return nil
end

local function nextSize(axis, grow, window, monitor)
    if not (monitor.workingFrame and window.frame and monitor.innerGap) then return nil end
    local dimension = axis == "horizontal" and "width" or "height"
    local gap = monitor.innerGap
    local span = monitor.workingFrame[dimension] + (edgeGaps and 0 or 2 * gap) - gap
    if span <= 0 then return nil end
    -- Niri resolves p% as span * p / 100 - gap. Allow one pixel of rounding.
    local current = 100 * (window.frame[dimension] + gap) / span
    local tolerance = math.max(0.5, 100 / span)
    for i = 1, #percentages do
        local target = percentages[grow and i or #percentages + 1 - i]
        if (grow and target > current + tolerance) or (not grow and target < current - tolerance) then
            return tostring(target) .. "%"
        end
    end
    return nil
end

local function niriResize(ctx, axis, grow, stepped)
    if ctx.layout ~= "niri" then
        if not stepped then wm.dispatch(cmd.resize(axis, grow and "grow" or "shrink")) end
        return
    end
    local window = rowWithId(ctx.workspaceWindows, ctx.windowId)
    if not window or window.floating or window.fullscreen then return end
    local monitor = rowWithId(ctx.monitors, window.monitor)
    if not monitor or not monitor.orientation then return end
    local size = grow and "+5%" or "-5%"
    if stepped then size = nextSize(axis, grow, window, monitor) end
    if size then
        local action = axis == monitor.orientation and "set-container-primary-span" or "set-window-secondary-span"
        wm.dispatch("window", action, window.id, size)
    end
end

for _, row in ipairs({ { "H", "horizontal", false }, { "L", "horizontal", true },
                       { "J", "vertical", true }, { "K", "vertical", false } }) do
    local key, axis, grow = row[1], row[2], row[3]
    bind(key, function(ctx) niriResize(ctx, axis, grow, false) end,
        { mode = "adjust", repeatWhileHeld = true, reads = { "workspaceWindows", "monitors", "details" } })
    bind("Shift+" .. key, function(ctx) niriResize(ctx, axis, grow, true) end,
        { mode = "adjust", repeatWhileHeld = true, reads = { "workspaceWindows", "monitors", "details", "frames" } })
end

bind("T", wm.act.launch(helper("tile")), { mode = "adjust" })
bind("W", wm.act.launch(helper("floating")), { mode = "adjust" })
bind("F", wm.act.launch(helper("fullscreen")), { mode = "adjust" })
bind("M", minimize, { mode = "adjust" })
bind("Space", cmd.toggleWorkspaceLayout(), { mode = "adjust" })

bind("R", function()
    wm.dispatch(main)
    wm.dispatch("shell", "profile", "default")
end, { mode = "admin" })
bind("P", function()
    wm.dispatch(main)
    wm.launch(helper("pause"))
end, { mode = "admin" })
