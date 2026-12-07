local sbar = require('sketchybar')
local json = require('dkjson')
local util = require('plugins.util')
local theme = require('plugins.theme')
local spacing = require('plugins.spacing')
local state = require('plugins.omniwm.window-state')
sbar.add('item', 'omniwm.windows.end', {position='left', drawing=false, width=0})
local windows, by_id, workspace_focus = {}, {}, {}
local focus_revision = 0
local positions, groups = {}, {}
local limit = 6
local icon_width = 20
local function caption(w)
  return ((w.app or {}).name or 'Window') .. ' — ' .. (w.title or '')
end
local function group(display)
  if groups[display] then return groups[display] end
  local prefix = 'omniwm.windows.d' .. display
  local g = {display=display, prefix=prefix, slots={}, edges={}, popup_rows={}, current={}}
  g.title = sbar.add('item', prefix .. '.title', {position='left', display=display, drawing=false,
    padding_left=spacing.between-spacing.inside/2,
    icon={drawing=false}, label={string='', max_chars=28, padding_left=0}})
  local order = {}
  local function edge(which)
    local name = prefix .. '.' .. which
    g.edges[which] = sbar.add('item', name, {position='left', display=display, drawing=false,
      width=3, padding_left=0, padding_right=0, icon={drawing=false}, label={drawing=false},
      background={drawing=false}})
    order[#order+1] = name
  end
  edge('start')
  for index = 1, limit do
    local name = prefix .. '.slot' .. index
    local icon = sbar.add('item', name, {position='left', display=display, drawing=false,
      width=icon_width, padding_left=0, padding_right=0,
      icon={drawing=false}, label={drawing=false},
      background={drawing=true, color=0x00000000, border_width=0, height=20,
        image={string='', scale=0.5625, padding_left=1, padding_right=1}},
      popup={align='left', background={color=theme.bar, corner_radius=6}}})
    local detail = sbar.add('item', name .. '.title', {position='popup.' .. name,
      icon={drawing=false}, label={max_chars=60, padding_left=8, padding_right=8}})
    icon:subscribe('mouse.entered', function() icon:set({popup={drawing=true}}) end)
    icon:subscribe('mouse.exited', function() icon:set({popup={drawing=false}}) end)
    g.slots[index] = {icon=icon, detail=detail}
    order[#order+1] = name
  end
  local overflow_name = prefix .. '.overflow'
  g.overflow = sbar.add('item', overflow_name, {position='left', display=display, drawing=false,
    icon={drawing=false}, padding_left=0, padding_right=0,
    label={padding_left=4, padding_right=4},
    popup={align='left', background={color=theme.bar, corner_radius=6, border_width=1, border_color=theme.muted}}})
  -- Overflow has no fixed bound. Populate its popup only when opened, keeping
  -- all item creation/removal out of workspace and window event callbacks.
  g.overflow:subscribe('mouse.clicked', function()
    if g.popup_open then
      g.overflow:set({popup={drawing=false}})
      g.popup_open = false
      return
    end
    for _, row in ipairs(g.popup_rows) do sbar.remove(row) end
    g.popup_rows = {}
    for index = limit + 1, #g.current do
      local w = g.current[index]
      local app = w.app or {}
      local row = sbar.add('item', prefix .. '.extra' .. index, {position='popup.' .. overflow_name,
        display=display, padding_left=0, padding_right=0, icon={drawing=false},
        label={string=caption(w), color=theme.text, max_chars=48, padding_left=30, padding_right=8},
        background={drawing=true, color=0x00000000, height=20,
          image={string='app.' .. (app.bundleId or app.name or ''), scale=0.5625, padding_left=7, padding_right=7}}})
      g.popup_rows[#g.popup_rows+1] = row
    end
    g.popup_open = #g.popup_rows > 0
    g.overflow:set({popup={drawing=g.popup_open}})
  end)
  g.overflow:subscribe('mouse.exited.global', function()
    g.popup_open = false
    g.overflow:set({popup={drawing=false}})
  end)
  order[#order+1] = overflow_name
  edge('stop')
  -- Commit and position hidden slots before drawing their bracket for the first time.
  local positioned = {prefix .. '.title', table.unpack(order)}
  util.move_before(positioned, 'omniwm.windows.end')
  g.pill = sbar.add('bracket', prefix .. '.pill', order,
    {padding_left=0, padding_right=0,
      background={drawing=false, color=theme.workspace, corner_radius=11, height=22, border_width=0}})
  groups[display] = g
  return g
end
local function render_group(g)
  local selection = workspace_focus[g.workspace.id]
  local focused = selection and by_id[selection.id]
  local text = ''
  if focused and focused.workspace and focused.workspace.id == g.workspace.id then
    text = focused.title and focused.title ~= '' and focused.title or (focused.app or {}).name or ''
  end
  util.set(g.title, {drawing=text ~= '', label=text})
  local current = state.ordered(state.visible(windows, g.workspace), positions)
  local snapshot = {}
  for _, w in ipairs(current) do snapshot[#snapshot+1] = w.id .. ':' .. caption(w) end
  local signature = table.concat(snapshot, '\n')
  g.current = current
  -- A popup snapshot must not survive a workspace/window change.
  if g.popup_open and g.signature ~= signature then
    g.popup_open = false
    g.overflow:set({popup={drawing=false}})
  end
  g.signature = signature
  for index, slot in ipairs(g.slots) do
    local w = current[index]
    if w then
      local app = w.app or {}
      if slot.window ~= w.id then slot.icon:set({popup={drawing=false}}) end
      slot.window = w.id
      util.set(slot.icon, {drawing=true,
        background={image={string='app.' .. (app.bundleId or app.name or '')}}})
      util.set(slot.detail, {label=caption(w)})
    else
      if slot.window then slot.icon:set({popup={drawing=false}}) end
      slot.window = nil
      util.set(slot.icon, {drawing=false})
    end
  end
  util.set(g.overflow, {drawing=#current > limit, label='+' .. math.max(0, #current-limit)})
  for _, edge in pairs(g.edges) do util.set(edge, {drawing=#current > 0}) end
  util.set(g.pill, {background={drawing=#current > 0}})
end
local function remove_group(g)
  sbar.remove(g.title)
  sbar.remove(g.pill)
  for _, slot in ipairs(g.slots) do sbar.remove(slot.detail); sbar.remove(slot.icon) end
  for _, row in ipairs(g.popup_rows) do sbar.remove(row) end
  sbar.remove(g.overflow)
  for _, edge in pairs(g.edges) do sbar.remove(edge) end
end
local function render()
  for _, g in pairs(groups) do render_group(g) end
end
local function set_workspaces(rows, query_revision)
  local active = {}
  for _, row in ipairs(rows) do
    local cached = workspace_focus[row.id]
    -- An in-flight query must not overwrite a newer live focus event.
    if not cached or (cached.revision == 0 and row.focusedWindowId)
        or (query_revision and cached.revision <= query_revision) then
      workspace_focus[row.id] = {id=row.focusedWindowId, revision=query_revision or 0}
    end
    if row['workspace-is-visible'] then
      local display = row['monitor-appkit-nsscreen-screens-id']
      local g = group(display)
      g.workspace = {id=row.id}
      active[display] = true
    end
  end
  for display, g in pairs(groups) do
    if not active[display] then
      remove_group(g)
      groups[display] = nil
    end
  end
  render()
end
sbar.add('event', 'omniwm_windows')
local listener = sbar.add('item', 'omniwm.windows.listener', {drawing=false})
listener:subscribe('omniwm_windows', function(env)
  -- SbarLua decodes JSON environment values before invoking callbacks.
  local payload = env.DATA
  if type(payload) == 'string' then payload = json.decode(payload) end
  if type(payload) ~= 'table' then return end
  if env.EVENT == 'focus' then
    local w = payload.window
    if w and w.workspace then
      focus_revision = focus_revision + 1
      workspace_focus[w.workspace.id] = {id=w.id, revision=focus_revision}
      by_id[w.id] = w
    end
  elseif env.EVENT == 'windows-changed' then
    windows = payload.windows or {}
    local live = {}
    by_id = {}
    for _, w in ipairs(windows) do live[w.id] = true; by_id[w.id] = w end
    for id in pairs(positions) do if not live[id] then positions[id] = nil end end
  elseif env.EVENT == 'active-workspace' then
    local ws = payload.workspace
    if ws and not workspace_focus[ws.id] then
      workspace_focus[ws.id] = {id=ws.focusedWindowId, revision=0}
    end
  else
    return
  end
  render()
end)
return {render=render, set_workspaces=set_workspaces, focus_revision=function() return focus_revision end}
