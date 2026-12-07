-- Reserve the bar clearance that macOS does not include in its usable frame.
local sbar = require('sketchybar')
local util = require('plugins.util')
local display = require('plugins.aerospace.display-metrics')
local M = {}
function M.plan(screens, monitors)
  return display.plan(screens, monitors)
end
function M.setup()
  local item = sbar.add('item', 'bar.height', {position='left', drawing=false})
  local busy, dirty = false, false
  local generation, settling = 0, false
  local sync
  sync = function(attempt)
    if settling then dirty = true; return end
    if busy then dirty = true; return end
    busy, dirty = true, false
    attempt = attempt or 1
    local function measured(screens, monitors)
      local ok, properties, gaps = pcall(M.plan, screens, monitors)
      if not ok then
        busy = false
        io.stderr:write('display: Cannot measure bar clearance: ', tostring(properties), '\n')
        if attempt < 3 then sbar.delay(1, function() sync(attempt+1) end); return end
      else
        local config = os.getenv('XDG_CONFIG_HOME') or os.getenv('HOME') .. '/.config'
        local command = 'lua ' .. util.quote(config .. '/wm/wm-config.lua') .. ' aerospace --bar-gaps'
        for _, gap in ipairs(gaps) do command = command .. (' %d:%d'):format(gap.id, gap.top) end
        util.exec(command, function(result, status)
          local function finish()
            busy = false
            if dirty then sbar.delay(0.25, sync) end
          end
          if status == 0 and type(result) == 'string' and result ~= '' then
            util.exec('aerospace reload-config', finish)
          else finish() end
        end)
        return
      end
      if dirty then sbar.delay(0.25, sync) end
    end
    util.macos(display.metrics, function(screens, code)
      if code ~= 0 or type(screens) ~= 'table' then measured({}, {}); return end
      local monitors = {}
      for _, screen in ipairs(screens) do
        monitors[#monitors+1] = {['monitor-id']=screen.screen,
          ['monitor-appkit-nsscreen-screens-id']=screen.screen}
      end
      local ok, properties = pcall(M.plan, screens, monitors)
      if not ok then measured({}, {}); return end
      sbar.bar(properties)
      util.exec("aerospace list-monitors --json --format '%{monitor-id} %{monitor-appkit-nsscreen-screens-id}'",
        function(monitors, status)
          measured(screens, status == 0 and type(monitors) == 'table' and monitors or {})
        end)
    end)
  end
  item:subscribe('forced', function() sync() end)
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
