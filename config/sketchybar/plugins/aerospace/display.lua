-- Reserve the bar clearance that macOS does not include in its usable frame.
local sbar = require('sketchybar')
local util = require('plugins.util')
local M = {}
function M.setup()
  local item = sbar.add('item', 'bar.height', {position='left', drawing=false})
  local busy, dirty = false, false
  local generation, settling = 0, false
  local sync
  sync = function()
    if settling or busy then dirty = true; return end
    busy, dirty = true, false
    local config = os.getenv('XDG_CONFIG_HOME') or os.getenv('HOME') .. '/.config'
    util.exec(util.quote(config .. '/wm/wm.sh') .. ' sync-displays', function(properties, status)
      busy = false
      if status == 0 and type(properties) == 'table' then sbar.bar(properties) end
      if dirty then sbar.delay(0.25, sync) end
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
