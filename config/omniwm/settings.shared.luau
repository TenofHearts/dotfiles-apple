-- Shared OmniWM preferences, required by the local settings.luau entrypoint.
local remoteDesktopPassThrough = {
  "Left Option+Shift+Semicolon",
  "Left Option+Escape",
  "Left Option+Shift+Escape",
  "Left Option+H", "Left Option+J", "Left Option+K", "Left Option+L",
  "Left Option+1", "Left Option+2", "Left Option+3", "Left Option+4", "Left Option+5",
  "Left Option+6", "Left Option+7", "Left Option+8", "Left Option+9",
  "Left Option+M", "Left Option+Q", "Left Option+Grave",
  "Option+Tab", "Option+Shift+Tab",
}

return {
  general = {
    animationSpeed = 1, animationsEnabled = true, defaultLayoutType = "dwindle",
    hotkeysEnabled = true, hyperKeyModifiers = "Control+Option+Shift+Command",
    ipcEnabled = true, preventSleepEnabled = false, systemHyperTrigger = "None", updateChecksEnabled = true,
  },
  appearance = { tabRailAppIcons = true },
  borders = {
    enabled = false, width = 1,
    color = { red = 0.118, green = 0.4, blue = 0.961, alpha = 1 },
    darkColor = { red = 0.537, green = 0.706, blue = 0.98, alpha = 1 },
    glow = { enabled = true, opacity = 0.3, radius = 7 },
    gradient = {
      direction = "topLeftToBottomRight", enabled = true,
      start = { red = 0.118, green = 0.4, blue = 0.961, alpha = 1 },
      ["end"] = { red = 0.533, green = 0.337, blue = 0.956, alpha = 1 },
      dark = {
        start = { red = 0.537, green = 0.706, blue = 0.98, alpha = 1 },
        ["end"] = { red = 0.796, green = 0.651, blue = 0.969, alpha = 1 },
      },
    },
  },
  clipboard = { historyEnabled = false },
  dwindle = {
    defaultSplitRatio = 1, moveToRootStable = true, smartSplit = false, splitWidthMultiplier = 1, useGlobalGaps = true,
    -- A large custom cap fills the tiled frame with gaps; "fill" ignores them.
    singleWindowFit = "100000x100000",
  },
  focus = {
    crossesMonitorAtEdge = true, followsMouse = false, followsWindowToMonitor = true, lockModifier = "off",
    moveCrossesMonitorAtEdge = true, moveMouseToFocusedWindow = false, raiseOnMouseFocus = false,
  },
  gaps = { fullscreenUsesOuterGaps = false, size = 4, outer = { bottom = 8, left = 8, right = 8, top = 8 } },
  gestures = {
    fingerCount = 3, invertDirection = true, overviewGestureEnabled = true, overviewGestureFingerCount = 4,
    scrollEnabled = true, scrollModifierKey = "optionShift", scrollSensitivity = 5, trackpadScrollStyle = "momentum",
    windowGestureSensitivity = 1, windowMoveEnabled = false, windowMoveFingerCount = 4, windowResizeEnabled = false,
    windowResizeFingerCount = 3, workspaceSwipeAxis = "vertical", workspaceSwipeEnabled = true, workspaceSwipeFingerCount = 3,
  },
  hiddenBar = { enabled = false },
  island = { enabled = true },
  mouseWarp = { enabled = true },
  niri = {
    alwaysCenterSingleColumn = false, centerFocusedColumn = "onOverflow", defaultContainerPrimarySpan = 1,
    edgeGaps = true, edgePeekPercent = 1, fitToVisibleContainerCount = false, infiniteLoop = false,
    containerPrimarySpanPresets = { 1/3, 0.5, 2/3 }, resizeStepPercent = 5,
    singleWindowFit = "100000x100000", visibleContainerCount = 1,
  },
  overview = {
    enabled = true, invertScrollDirection = false, matchFocusBorder = true, mouseScrollSpeed = 1, zoom = 0.9,
    backdrop = { red = 0.05, green = 0.05, blue = 0.08, alpha = 1 },
    windowBorders = {
      hovered = { red = 0.4, green = 0.6, blue = 1, alpha = 1 },
      normal = { red = 0.3, green = 0.3, blue = 0.35, alpha = 0.5 },
      selected = { red = 0.3, green = 0.8, blue = 0.4, alpha = 1 },
    },
  },
  quakeTerminal = { enabled = false },
  -- OmniWM supplies bar.layout only while showLayout is enabled.
  statusBar = { showLayout = true, showAppNames = false, showIcon = true, showWorkspaceName = false, useWorkspaceId = false },
  workspaceBar = {
    enabled = true, fullWidth = true, hideEmptyWorkspaces = true, hideInNativeFullscreen = true, hoverPreviewsEnabled = false,
    position = "overlappingMenuBar", reserveLayoutSpace = true,
  },
  windowSwitcher = {
    -- Option+Tab is bound in init.luau so appRules passThrough can yield it to remote desktop clients.
    enabled = true, commandTab = "allWorkspaces", optionTab = "disabled",
    order = "lastUsed", scope = "allWorkspaces", showFooter = false,
  },
  -- An explicit list leaves omitted global actions unassigned, except undo and redo.
  hotkeys = { { id = "undo", binding = "Unassigned" }, { id = "redo", binding = "Unassigned" } },
  appRules = {
    -- Pass OmniWM shortcuts through while remote desktop clients are focused.
    { bundleId = "com.microsoft.rdc.macos", id = "9E6CDDD9-F9A5-4283-907B-9F25CD57B60F", passThrough = remoteDesktopPassThrough },
    { bundleId = "", appNameSubstring = "freerdp", id = "6396EA02-631D-4B56-8DD8-0DF4057DD468", passThrough = remoteDesktopPassThrough },
    -- Float secondary WeChat windows while preserving the main chat window.
    { bundleId = "com.tencent.xinWeChat", id = "4F019BBB-8EBB-457D-A7A0-B34AF16ACA37", layout = "float", titleRegex = "(?is)^(?!(?:微信|WeChat|Weixin)$).*$" },
    { bundleId = "com.google.Chrome", id = "D0DDB6A1-E2D5-4843-AD52-5E0494A076FF", layout = "float", titleRegex = "[Pp]icture.in.[Pp]icture" },
    { bundleId = "org.mozilla.firefox", id = "3E3BBE78-925D-44AC-997F-141586EB423F", layout = "float", titleRegex = "[Pp]icture.in.[Pp]icture" },
    { bundleId = "com.apple.Safari", id = "DC766041-38C5-41BE-A7BD-D2E5E96BC7DA", layout = "float", titleRegex = "[Pp]icture.in.[Pp]icture" },
    { bundleId = "com.microsoft.edgemac", id = "F01D7F22-290E-43DF-8878-AA873CA3539E", layout = "float", titleRegex = "[Pp]icture.in.[Pp]icture" },
    { bundleId = "com.brave.Browser", id = "2748D756-915A-426A-BC0A-581E428CF28B", layout = "float", titleRegex = "[Pp]icture.in.[Pp]icture" },
    { bundleId = "app.zen-browser.zen", id = "4C4120A9-6CED-4F77-9EBB-58A8D5D7C815", layout = "float", titleRegex = "[Pp]icture.in.[Pp]icture" },
  },
  workspaces = {
    { name = "1", id = "81F80975-AE08-5E39-9D39-4ED8B2E079DC", layoutType = "dwindle", monitorAssignment = { type = "main" } },
    { name = "2", id = "51D9F97D-7213-5EFA-9547-0AF15E82D4C4", layoutType = "dwindle", monitorAssignment = { type = "main" } },
    { name = "3", id = "85A2AA78-92E1-50C4-9685-21ADF0CB38E6", layoutType = "dwindle", monitorAssignment = { type = "main" } },
    { name = "4", id = "F898409A-7F2A-5C12-A964-BC2064D62B25", layoutType = "dwindle", monitorAssignment = { type = "main" } },
    { name = "5", id = "FD06AB0A-0FC0-5EB7-8029-A02F26368C1B", layoutType = "dwindle", monitorAssignment = { type = "main" } },
    { name = "6", id = "296A220A-0448-54AF-BC9E-24E49E7DC2F4", layoutType = "dwindle", monitorAssignment = { type = "main" } },
    { name = "7", id = "8317141C-0C87-57A4-ABE0-F7880DCCC6AF", layoutType = "dwindle", monitorAssignment = { type = "main" } },
    { name = "8", id = "F4B4624B-DC12-5B7E-89C1-D9682530D249", layoutType = "dwindle", monitorAssignment = { type = "main" } },
    { name = "9", id = "2D6B288E-235F-54FB-B433-1056A4A39DA8", layoutType = "dwindle", monitorAssignment = { type = "main" } },
  },
}
