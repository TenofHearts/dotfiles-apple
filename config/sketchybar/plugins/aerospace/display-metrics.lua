local M = {}
function M.properties(screens)
  assert(#screens > 0, 'No display measurements')
  local heights = {}
  for _, screen in ipairs(screens) do
    assert(type(screen.menuBarHeight) == 'number', 'Native menu height is unavailable')
    local kind = screen.notch and 'notch' or 'plain'
    heights[kind] = math.min(heights[kind] or screen.menuBarHeight, screen.menuBarHeight)
  end
  local properties = {}
  for kind, height in pairs(heights) do
    properties[kind == 'notch' and 'notch_display_height' or 'height'] = math.floor(height)
  end
  return properties
end

function M.gaps(screens, monitors, properties)
  local ids, seen = {}, {}
  for _, monitor in ipairs(monitors) do
    ids[monitor['monitor-appkit-nsscreen-screens-id']] = monitor['monitor-id']
  end
  local gaps = {}
  for _, screen in ipairs(screens) do
    local id = assert(ids[screen.screenIndex], 'Display topology is changing')
    seen[screen.screenIndex] = true
    local height = properties[screen.notch and 'notch_display_height' or 'height']
    gaps[#gaps+1] = {id=id, top=math.ceil(math.max(0, height - screen.visibleTopInset) + 8)}
  end
  for id in pairs(ids) do assert(seen[id], 'Display topology is changing') end
  table.sort(gaps, function(a, b) return a.id < b.id end)
  return gaps
end
return M
