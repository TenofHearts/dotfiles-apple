--!strict
-- OmniWM Flex shortcuts. Left Option is the modifier received after Karabiner.
local wm = omniwm
local globalChords: {string} = {}
local function bind(chord: string, action: ConfigAction | ConfigFunction, options: any?)
    if not (options and options.mode) then table.insert(globalChords, chord) end
    if type(action) == "function" then
        wm.keymap.set(chord, action, options)
    else
        wm.keymap.set(chord, action, options)
    end
end
local cmd = wm.cmd
local command = wm.keymap.mode("command")
local move = wm.keymap.mode("move")
local adjust = wm.keymap.mode("adjust")
local admin = wm.keymap.mode("admin")
local main = cmd.exitKeyboardMode()

local function helper(...: string)
    return { "/bin/sh", "-c", 'exec "${XDG_CONFIG_HOME:-$HOME/.config}/wm/wm.sh" "$@"', "wm.sh", ... }
end

-- Coalesce display changes while macOS settles.
local pending: ConfigTimer? = nil
local function syncDisplays()
    if pending and pending.rearm(2) then return end
    pending = wm.timer({ afterSeconds = 2 }, function()
        pending = nil
        wm.launch(helper("sync-displays"))
    end)
end
wm.on("monitor.added", syncDisplays)
wm.on("monitor.removed", syncDisplays)
wm.on("monitor.layout_changed", syncDisplays)
wm.on("system.wake", syncDisplays)
syncDisplays()

local activeMode = "normal"
wm.on("keybinds.submap", function(event)
    activeMode = event.name
    wm.dispatch("shell", "set", "mode", activeMode == "normal" and "main" or activeMode)
end)
wm.on("config.reloaded", function()
    syncDisplays()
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
-- Bound here with Left Option (instead of settings.windowSwitcher.optionTab) so Karabiner's RDP Left->Right Option remap and passThrough yield it to remote desktop clients.
bind("Left Option+Tab", cmd.windowSwitcher("next", "visible-workspaces"))
bind("Left Option+Shift+Tab", cmd.windowSwitcher("previous", "visible-workspaces"))
local settings = require("./settings")
if settings.quakeTerminal and settings.quakeTerminal.enabled then
    bind("Left Option+Grave", function()
        if activeMode == "normal" then wm.dispatch(cmd.toggleQuakeTerminal()) end
    end)
end

local edgeGaps = not settings.niri or settings.niri.edgeGaps ~= false
local resizeStep = (settings.niri and settings.niri.resizeStepPercent) or 5
local percentages = { 25, 33, 50, 100 }

local function rowWithId<T>(rows: {read [number]: T}?, id: string?): T?
    for _, row in ipairs(rows or {}) do
        if (row :: any).id == id then return row end
    end
    return nil
end

local function nextSize(axis: string, grow: boolean, window: ConfigWindowRow, monitor: ConfigMonitorRow)
    local current, tolerance
    if axis == monitor.orientation and window.columnSpan then
        current, tolerance = 100 * window.columnSpan, 0.5
    else
        -- Secondary spans have no direct Flex field.
        local frame, area, gap = window.frame, monitor.workingFrame, monitor.innerGap
        if not (area and frame and gap) then return nil end
        local span = (axis == "horizontal" and area.width or area.height) + (edgeGaps and -gap or gap)
        if span <= 0 then return nil end
        current = 100 * ((axis == "horizontal" and frame.width or frame.height) + gap) / span
        tolerance = math.max(0.5, 100 / span)
    end
    for i = 1, #percentages do
        local target = percentages[grow and i or #percentages + 1 - i]
        if (grow and target > current + tolerance) or (not grow and target < current - tolerance) then
            return tostring(target) .. "%"
        end
    end
    return nil
end

local function niriResize(ctx: ConfigContext, axis: "horizontal" | "vertical", grow: boolean, stepped: boolean)
    if ctx.layout ~= "niri" then
        if not stepped then wm.dispatch(cmd.resize(axis, grow and "grow" or "shrink")) end
        return
    end
    local window = rowWithId(ctx.workspaceWindows, ctx.windowId)
    if not window or window.floating or window.fullscreen then return end
    local monitor = rowWithId(ctx.monitors, window.monitor)
    if not monitor or not monitor.orientation then return end
    local size = if stepped then nextSize(axis, grow, window, monitor)
        else (grow and "+" or "-") .. tostring(resizeStep) .. "%"
    if size then
        if axis == monitor.orientation then
            wm.dispatch("window", "set-container-primary-span", window.id, size)
        else
            wm.dispatch("window", "set-window-secondary-span", window.id, size)
        end
    end
end

local function resizeKeys(key: string, axis: "horizontal" | "vertical", grow: boolean)
    bind(key, function(ctx: ConfigContext) niriResize(ctx, axis, grow, false) end,
        { mode = "adjust", repeatWhileHeld = true, reads = { "workspaceWindows", "monitors", "details" } })
    bind("Shift+" .. key, function(ctx: ConfigContext) niriResize(ctx, axis, grow, true) end,
        { mode = "adjust", repeatWhileHeld = true, reads = { "workspaceWindows", "monitors", "details", "frames", "columns" } })
end
resizeKeys("H", "horizontal", false)
resizeKeys("L", "horizontal", true)
resizeKeys("J", "vertical", true)
resizeKeys("K", "vertical", false)

local function adjustWindow(ctx: ConfigContext, key: string)
    if key == "W" then wm.dispatch(cmd.toggleFocusedWindowFloating()) return end
    if key == "F" then wm.dispatch(cmd.toggleFullscreen()) return end
    local window = rowWithId(ctx.workspaceWindows, ctx.windowId)
    if not window or window.mode ~= "floating" then return end
    wm.dispatch(cmd.toggleFocusedWindowFloating())
    if window.manualOverride == "force-float" then
        -- Clearing the override may already have tiled it. Read fresh state first.
        wm.timer({ afterSeconds = 1 }, function(nextCtx: ConfigContext)
            if nextCtx.windowId ~= window.id then return end
            local updated = rowWithId(nextCtx.workspaceWindows, window.id)
            if updated and updated.mode == "floating" and not updated.manualOverride then
                wm.dispatch(cmd.toggleFocusedWindowFloating())
            end
        end, { reads = { "workspaceWindows", "details" } })
    end
end

for _, key in ipairs({ "T", "W", "F" }) do
    bind(key, function(ctx: ConfigContext)
        if ctx.windowId then adjustWindow(ctx, key) return end
        -- Flex rule.apply needs a managed target. The CLI can admit an unmanaged one.
        wm.launch(helper("admit"), function(result, fresh)
            if result.code == 0 and fresh.windowId and fresh.workspace == ctx.workspace
                and (not ctx.bundleId or fresh.bundleId == ctx.bundleId) then
                adjustWindow(fresh, key)
            end
        end, { reads = { "workspaceWindows", "details" } })
    end, { mode = "adjust", reads = { "workspaceWindows", "details" } })
end
bind("M", minimize, { mode = "adjust" })
bind("Space", cmd.toggleWorkspaceLayout(), { mode = "adjust" })

bind("R", function()
    wm.dispatch(main)
    wm.launch(helper("profile"))
    syncDisplays()
end, { mode = "admin" })
bind("P", function()
    wm.dispatch(main)
    wm.launch(helper("pause"))
end, { mode = "admin" })

wm.rule({ bundleId = "com.microsoft.rdc.macos", passThrough = globalChords })
wm.rule({ appNameSubstring = "freerdp", passThrough = globalChords })
