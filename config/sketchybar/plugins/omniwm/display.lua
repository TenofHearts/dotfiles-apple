-- Size SketchyBar from native menu measurements, then publish its top gaps.
local sbar = require('sketchybar')
local util = require('plugins.util')
local state = require('plugins.omniwm.state')
local display = require('plugins.wm.display')
local uv = require('luv')
local config_files = require('plugins.wm.config')
local M = {}
local metrics = display.metrics:gsub("ObjC.import%('CoreGraphics'%);", [=[ObjC.import('CoreGraphics');
ObjC.bindFunction('CGDisplayCreateUUIDFromDisplayID', ['id', ['unsigned int']]);]=])
metrics = metrics:gsub('screen: i %+ 1,', [=[screen: i + 1,
        displayId: Number(ObjC.unwrap(screen.deviceDescription.objectForKey('NSScreenNumber'))),
        uuid: ObjC.unwrap(ObjC.castRefToObject($.CFUUIDCreateString(null, $.CGDisplayCreateUUIDFromDisplayID(
            Number(ObjC.unwrap(screen.deviceDescription.objectForKey('NSScreenNumber'))))))),]=])
M.metrics = metrics
function M.bar_properties(screens)
  local monitors = {}
  for _, screen in ipairs(screens) do
    monitors[#monitors+1] = {['monitor-id']=screen.screen,
      ['monitor-appkit-nsscreen-screens-id']=screen.screen}
  end
  return display.plan(screens, monitors)
end
function M.plan(screens, envelope)
  local monitors, by_id, screen_ids = {}, {}, {}
  for _, screen in ipairs(screens) do screen_ids['display:' .. screen.displayId] = screen.screen end
  for _, monitor in ipairs(assert(state.payload(envelope).displays)) do
    local screen = assert(screen_ids[monitor.id], 'Display topology is changing')
    monitors[#monitors+1] = {['monitor-id']=screen, ['monitor-appkit-nsscreen-screens-id']=screen}
    by_id[screen] = monitor
  end
  local properties, gaps = display.plan(screens, monitors)
  local lines = {'-- Written by SketchyBar from current display measurements.', 'return {'}
  for _, gap in ipairs(gaps) do
    local monitor, screen = by_id[gap.id], screens[gap.id]
    assert(screen.uuid and screen.uuid ~= '', 'Display UUID unavailable')
    -- OmniWM applies the edge inset before intersecting the visible frame.
    lines[#lines+1] = ('  { id = %q, monitorDisplayUUID = %q, monitorDisplayId = %d, monitorName = %q, outerGapTop = %.1f },')
      :format(screen.uuid, screen.uuid, screen.displayId, monitor.name, gap.top + screen.inset)
  end
  lines[#lines+1] = '}\n'
  return properties, table.concat(lines, '\n')
end
function M.setup()
  local item = sbar.add('item', 'bar.height', {position='left', drawing=false})
  local busy, dirty, settling, generation = false, false, false, 0
  local sync
  sync = function(attempt)
    if settling or busy then dirty = true; return end
    busy, dirty = true, false
    attempt = attempt or 1
    local function finish(error_message)
      busy = false
      if error_message then
        io.stderr:write('omniwm-display: ', tostring(error_message), '\n')
        if attempt < 3 then sbar.delay(1, function() sync(attempt+1) end); return end
      end
      if dirty then sbar.delay(0.25, sync) end
    end
    util.macos(metrics, function(screens, code)
      if code ~= 0 or type(screens) ~= 'table' then finish('Cannot measure menus'); return end
      -- Keep bar geometry correct even when OmniWM or its config is unavailable.
      local ok, properties = pcall(M.bar_properties, screens)
      if not ok then finish(properties); return end
      sbar.bar(properties)
      local config = os.getenv('XDG_CONFIG_HOME') or os.getenv('HOME') .. '/.config'
      local _, _, _, measured = config_files.paths('omniwm')
      -- Never write through an unrelated install's link or edit a user's settings.
      if uv.fs_realpath(config .. '/omniwm/sketchybar-gaps.luau') ~= measured then finish(); return end
      util.exec(state.cli .. ' query displays --json', function(envelope, query_code)
        if query_code ~= 0 then finish('Cannot list monitors'); return end
        local success, err = pcall(function()
          local _, content = M.plan(screens, envelope)
          config_files.write(measured, content)
        end)
        finish(not success and err or nil)
      end)
    end)
  end
  item:subscribe('forced', function() sync() end)
  item:subscribe('omniwm_event', function(env)
    if env.EVENT == 'display-changed' then sync() end
  end)
  item:subscribe({'display_change', 'system_woke'}, function()
    generation = generation + 1
    local version = generation
    settling = true
    sbar.delay(3, function()
      if version ~= generation then return end
      settling = false
      sync()
    end)
  end)
end
return M
