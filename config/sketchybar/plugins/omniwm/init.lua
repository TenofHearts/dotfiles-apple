local sbar = require('sketchybar')
local theme = require('plugins.theme')
local util = require('plugins.util')
local spacing = require('plugins.spacing')
local badge = require('plugins.wm.badge')
local M = {}
local items, layouts, rows, occupied = {}, {}, {}, {}
local mode, controller
local generation, refreshing, pending = 0, false, false
local settling, topology_generation = false, 0
local refresh, highlight, schedule
local screens_cache
local function name(workspace) return 'omniwm.workspace.' .. util.hex(workspace) end
local function layout_name(display) return 'omniwm.layout.d' .. display end
local function set_layout(display, layout, defer_move)
  local item = layouts[display]
  local created = false
  if not item then
    item = badge.add(layout_name(display), {display=display, drawing=false})
    layouts[display], created = item, true
    if not defer_move then util.move_before({layout_name(display)}, 'omniwm.mode') end
  end
  badge.set_layout(item, layout)
  return created
end
local function style(workspace, active, monitor)
  local item = items[workspace]
  if not item then return end
  util.set(item, {display=monitor, drawing=active or occupied[workspace] or false,
    icon={color=active and theme.on_accent or theme.workspace_text},
    background={color=active and theme.active_workspace or theme.workspace}})
end
local function add(workspace)
  local item = sbar.add('item', name(workspace), {position='left', drawing=false,
    icon={string=workspace,
      font={family='Menlo', style=theme.workspace_font_style or 'Regular', size=12.0, typographical_width=true},
      width='dynamic', align='center', padding_left=8, padding_right=8},
    label={drawing=false},
    padding_left=spacing.inside/2, padding_right=spacing.inside/2,
    background={drawing=true, height=22, color=theme.workspace, corner_radius=11}})
  item:subscribe('mouse.clicked', function()
    generation = generation + 1
    highlight(workspace)
    sbar.exec(require('plugins.omniwm.state').cli .. ' workspace focus-name ' .. util.quote(workspace), function(_, code)
      if code ~= 0 then schedule() end
    end)
  end)
  items[workspace] = item
end
schedule = function()
  pending = true
  local version = generation
  sbar.delay(0.05, function()
    if version == generation then refresh() end
  end)
end
highlight = function(workspace)
  local display
  for _, row in ipairs(rows) do
    if row.workspace == workspace then display = row['monitor-appkit-nsscreen-screens-id'] end
  end
  if not display then return false end
  local changed = false
  for _, row in ipairs(rows) do
    if row['monitor-appkit-nsscreen-screens-id'] == display then
      local active = row.workspace == workspace
      changed = changed or row['workspace-is-visible'] ~= active
      row['workspace-is-visible'] = active
      style(row.workspace, active, display)
      if active then set_layout(display, row.layout) end
    end
  end
  require('plugins.omniwm.windows').set_workspaces(rows)
  return changed
end
refresh = function()
  if settling then pending = true; return end
  if refreshing then pending = true; return end
  refreshing, pending = true, false
  local version, results, remaining, failed = generation, {}, 2, false
  local function received(key, result, code)
    results[key] = result
    if code ~= 0 then failed = true end
    remaining = remaining - 1
    if remaining > 0 then return end
    refreshing = false
    if version ~= generation then schedule(); return end
    if failed or type(results.rows) ~= 'table' or type(results.occupied) ~= 'table' then
      util.set(controller, {label='Unavailable'})
      -- A transient query/display failure must not blank the last valid pills.
      screens_cache = nil -- A rejected topology must be measured again on retry.
      sbar.delay(2, refresh)
      return
    end
    util.set(controller, {label=''})
    rows, occupied = results.rows, {}
    for _, row in ipairs(results.occupied) do occupied[row.workspace] = true end
    local desired, active_displays, added_layouts = {}, {}, {}
    for _, row in ipairs(rows) do
      local workspace = row.workspace
      local display = row['monitor-appkit-nsscreen-screens-id']
      desired[workspace] = true
      if not items[workspace] then add(workspace) end
      style(workspace, row['workspace-is-visible'], display)
      if row['workspace-is-visible'] then
        active_displays[display] = true
        if set_layout(display, row.layout, true) then
          added_layouts[#added_layouts+1] = layout_name(display)
        end
      end
    end
    for workspace, item in pairs(items) do
      if not desired[workspace] then sbar.remove(item); items[workspace] = nil end
    end
    for display, item in pairs(layouts) do
      if not active_displays[display] then sbar.remove(item); layouts[display] = nil end
    end
    if #added_layouts > 0 then util.move_before(added_layouts, 'omniwm.mode') end
    require('plugins.omniwm.windows').set_workspaces(rows)
    -- Keep workspaces together before the window title in OmniWM's order.
    -- Reorder only permutes existing slots, so move items in one CLI batch.
    local order = {}
    for _, row in ipairs(rows) do order[#order+1] = name(row.workspace) end
    local membership = table.concat(order, '\n')
    if M.membership ~= membership then
      util.move_before(order, 'omniwm.workspaces.end')
      M.membership = membership
    end
    if pending then schedule() end
  end
  local state = require('plugins.omniwm.state')
  local topology = topology_generation
  local function query(screens, code)
    if code ~= 0 then received('rows', nil, code); received('occupied', nil, code); return end
    if topology == topology_generation then screens_cache = screens end
    util.exec(state.cli .. ' query workspaces --json', function(result, query_code)
      local ok, workspaces, filled = pcall(state.rows, result, screens)
      received('rows', ok and workspaces or nil, ok and query_code or 1)
      received('occupied', ok and filled or nil, ok and query_code or 1)
    end)
  end
  if screens_cache then query(screens_cache, 0)
  else util.macos(state.screens, query) end
end
function M.setup_workspaces()
  for i=1,9 do add(tostring(i)) end
  sbar.add('item', 'omniwm.workspaces.end', {position='left', drawing=false, width=0})
end
function M.setup()
  mode = badge.add('omniwm.mode', {label={string='…'}})
  sbar.add('event', 'omniwm_event')
  controller = sbar.add('item', 'omniwm.refresh', {position='left', drawing=false, update_freq=30})
  local config = os.getenv('CONFIG_DIR') or os.getenv('HOME') .. '/.config/sketchybar'
  local function refresh_mode()
    local state_path = (os.getenv('XDG_STATE_HOME') or os.getenv('HOME') .. '/.local/state') .. '/dotfiles/wm-mode'
    local file = io.open(state_path, 'r')
    local current = file and file:read('*l') or 'main'
    if file then file:close() end
    badge.set_mode(mode, current)
  end
  local function ensure(action)
    refresh_mode()
    sbar.exec('lua ' .. util.quote(config .. '/plugins/omniwm/stream.lua') .. ' ensure ' .. (action or 'check'))
  end
  local function invalidate_screens()
    topology_generation = topology_generation + 1
    screens_cache = nil
  end
  local settle_generation = 0
  local function settle()
    invalidate_screens()
    generation = generation + 1
    settle_generation = settle_generation + 1
    local version = settle_generation
    settling = true
    sbar.delay(3, function()
      if version ~= settle_generation then return end
      settling = false
      ensure('refresh')
      schedule()
    end)
  end
  controller:subscribe('omniwm_event', function(env)
    if env.EVENT == 'mode-changed' then
      refresh_mode() -- Read authoritative state; callback notifications may arrive late.
      return
    end
    -- A focused window can belong to the workspace being left, and replayed
    -- focus snapshots can be older than the active-workspace snapshot.
    if env.EVENT == 'focus' then return end
    if env.EVENT == 'display-changed' then
      if settling then settle(); return end
      invalidate_screens()
    end
    if not settling and env.WORKSPACE and env.WORKSPACE ~= '' then highlight(env.WORKSPACE) end
    generation = generation + 1
    if env.EVENT == 'workspace-requested' then return end
    schedule()
  end)
  controller:subscribe({'forced', 'routine', 'system_woke', 'display_change'}, function(env)
    if env.SENDER == 'system_woke' or (settling and env.SENDER == 'display_change') then settle(); return end
    if env.SENDER ~= 'routine' then invalidate_screens() end
    ensure(env.SENDER == 'forced' and 'replay' or 'check')
    -- Routine refresh catches occupancy changes that have no OmniWM event.
    generation = generation + 1
    schedule()
  end)
end
return M
