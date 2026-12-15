local json = require('dkjson')
local uv = require('luv')
local lfs = require('lfs')

local function query(command)
  local pipe = assert(io.popen(command))
  local output = pipe:read('*a')
  assert(pipe:close(), 'Display query failed')
  local rows, _, err = json.decode(output)
  assert(rows and #rows > 0, err or 'No displays')
  return rows
end

local function measure(root, backend)
  local probe = dofile(root .. '/config/wm/scripts/display-metrics.lua')
  local screens = query("/usr/bin/osascript -l JavaScript -e '" .. probe:gsub("'", "'\\''") .. "'")
  local seen = {}
  for _, screen in ipairs(screens) do
    if backend == 'omniwm' then
      assert(screen.uuid and screen.name and not seen[screen.uuid], 'Unstable display identity')
      seen[screen.uuid] = true
    end
    assert(screen.menuBarHeight and screen.menuBarHeight > 0, 'Menu bar unavailable')
  end
  return screens
end

local function mkdir(path)
  if path == '' or uv.fs_stat(path) then return end
  mkdir(path:match('^(.*)/') or '')
  local ok, message, code = uv.fs_mkdir(path, 448)
  assert(ok or code == 'EEXIST', message)
end

local function cached_rows(path)
  local chunk = loadfile(path, 't', {})
  if not chunk then return {} end
  local ok, rows = pcall(chunk)
  if not ok or type(rows) ~= 'table' then return {} end
  local valid = {}
  for _, row in ipairs(rows) do
    if type(row) == 'table' and type(row.monitorDisplayUUID) == 'string'
        and type(row.monitorName) == 'string' and type(row.height) == 'number' and row.height > 0 then
      valid[#valid+1] = row
    end
  end
  return valid
end

local function save_heights(root, config, screens)
  -- OmniShell rejects required modules symlinked outside the profile.
  local base = os.getenv('XDG_CONFIG_HOME') or os.getenv('HOME') .. '/.config'
  local dir = base .. '/omniwm/shell/default'
  mkdir(dir)
  local path = dir .. '/bar-heights.local.luau'
  -- Atomic replacement changes the cache inode. Lock a stable sibling instead.
  local lock <close> = assert(io.open(path .. '.lock', 'a'))
  for attempt = 1, 100 do
    if lfs.lock(lock, 'w') then break end
    assert(attempt < 100, 'Timed out waiting for the bar height cache')
    uv.sleep(25)
  end
  local rows = cached_rows(path)
  local by_uuid = {}
  for _, row in ipairs(rows) do by_uuid[row.monitorDisplayUUID] = row end
  for _, screen in ipairs(screens) do
    local row = by_uuid[screen.uuid]
    if not row then
      row = {id = screen.uuid, monitorDisplayUUID = screen.uuid}
      rows[#rows+1] = row
    end
    row.monitorName, row.height = screen.name, screen.menuBarHeight
  end
  table.sort(rows, function(a,b) return a.monitorDisplayUUID < b.monitorDisplayUUID end)
  local literal = dofile(root .. '/config/wm/scripts/omniwm-settings.lua').literal
  config.write(path, '-- Measured from Window Server; do not edit.\nreturn ' .. literal(rows, '') .. '\n')
end

local function retry(fn)
  for attempt = 1, 3 do
    local ok, result = pcall(fn)
    if ok then return result end
    if attempt == 3 then error(result) end
    uv.sleep(1000)
  end
end

local function sync_gaps(adapter, screens, properties, config)
  local gaps = retry(function()
    local monitors = query("aerospace list-monitors --json --format '%{monitor-id} %{monitor-appkit-nsscreen-screens-id}'")
    return adapter.gaps(screens, monitors, properties)
  end)
  local specs = {}
  for i, gap in ipairs(gaps) do specs[i] = ('%d:%d'):format(gap.id, gap.top) end
  config.set_bar_gaps(specs)
  local _, changed = config.generate('aerospace')
  if changed then
    retry(function() assert(os.execute('aerospace reload-config >&2')) end)
  end
end

return function(root, config, backend)
  local screens = retry(function() return measure(root, backend) end)
  if backend == 'omniwm' then return save_heights(root, config, screens) end
  local adapter = dofile(root .. '/config/sketchybar/plugins/aerospace/display-metrics.lua')
  local properties = adapter.properties(screens)
  -- SketchyBar can size itself even while AeroSpace is starting.
  print(json.encode(properties))
  local ok, err = pcall(sync_gaps, adapter, screens, properties, config)
  if not ok then io.stderr:write('AeroSpace gap sync failed: ', tostring(err), '\n') end
end
