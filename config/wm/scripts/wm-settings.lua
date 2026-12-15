local M = {}
local uv = require('luv')
local source = assert(uv.fs_realpath(debug.getinfo(1, 'S').source:sub(2)))
local root = assert(source:match('^(.*)/config/wm/scripts/wm%-settings.lua$'))
local omniwm = dofile(root .. '/config/wm/scripts/omniwm-settings.lua')
function M.read(path)
  local file = assert(io.open(path, 'r'))
  local content = file:read('*a'); file:close(); return content
end
function M.write(path, content, only_if_missing)
  local file = io.open(path, 'r')
  if file then
    local previous = file:read('*a'); file:close()
    if only_if_missing or previous == content then return false end
  end
  local fd, temporary = uv.fs_mkstemp(path .. '.tmp-XXXXXX')
  assert(fd, temporary)
  local ok, err = pcall(function()
    assert(uv.fs_write(fd, content, 0) == #content, 'Incomplete write to ' .. path)
    assert(uv.fs_fsync(fd))
  end)
  uv.fs_close(fd)
  if not ok then uv.fs_unlink(temporary); error(err) end
  if only_if_missing then
    -- A concurrent generator or GUI save wins; never replace its newly created file.
    local linked, message, code = uv.fs_link(temporary, path)
    assert(uv.fs_unlink(temporary))
    if code == 'EEXIST' then return false end
    assert(linked, message)
  else
    local renamed, message = uv.fs_rename(temporary, path)
    if not renamed then uv.fs_unlink(temporary); error(message) end
  end
  return true
end
function M.paths(backend, directory)
  directory = directory or root .. '/config/' .. backend
  if backend == 'omniwm' then
    return directory .. '/settings.shared.luau', directory .. '/monitors.local.luau',
      directory .. '/settings.luau'
  end
  assert(backend == 'aerospace', 'Unknown window manager')
  return directory .. '/aerospace.shared.toml', directory .. '/monitors.local.toml', directory .. '/aerospace.toml'
end
function M.set_bar_gaps(specs)
  local rows, seen, fallback = {}, {}, 8
  for _, spec in ipairs(specs) do
    local id, top = spec:match('^(%d+):(%d+)$')
    id, top = tonumber(id), tonumber(top)
    assert(id and id > 0 and top and top >= 8 and top <= 200, 'Invalid bar clearance: ' .. spec)
    assert(not seen[id], 'Duplicate display ID')
    seen[id] = true
    rows[#rows+1] = {id=id, top=top}
    fallback = math.max(fallback, top)
  end
  assert(#rows > 0, 'No display clearances')
  table.sort(rows, function(a, b) return a.id < b.id end)
  local values = {}
  for _, row in ipairs(rows) do
    values[#values+1] = ('{ monitor = { "%d" = %d } }'):format(row.id, row.top)
  end
  values[#values+1] = tostring(fallback)
  local content = '# Measured by SketchyBar; do not edit.\nouter.top = [' .. table.concat(values, ', ') .. ']\n'
  return M.write(root .. '/config/aerospace/sketchybar-gaps.local.toml', content)
end
function M.compose(backend, shared, local_settings)
  if backend == 'omniwm' then return omniwm.compose(shared, local_settings) end
  local header = '# Generated from the shared config and monitors.local.toml; edit those files.\n'
  assert(backend == 'aerospace', 'Unknown window manager')
  local section, assignments = nil, {}
  for line in (local_settings .. '\n'):gmatch('(.-)\n') do
    local table_name = line:match('^%s*%[([^%]]+)%]%s*$')
    if table_name then
      assert(table_name == 'workspace-to-monitor-force-assignment',
        'Only monitor assignments belong in monitors.local.toml')
      section = table_name
    elseif not line:match('^%s*$') and not line:match('^%s*#') then
      assert(section == 'workspace-to-monitor-force-assignment', 'Expected a local screen section')
      assignments[#assignments+1] = line
    end
  end
  if #assignments > 0 then
    assert(not shared:find('[workspace-to-monitor-force-assignment]', 1, true), 'Duplicate monitor assignments')
    shared = shared .. '\n[workspace-to-monitor-force-assignment]\n' .. table.concat(assignments, '\n') .. '\n'
  end
  return header .. shared
end
function M.generate(backend, directory, rebuild)
  if backend == 'omniwm' then return omniwm.generate(M, directory or root .. '/config/omniwm', rebuild) end
  local shared, local_path, runtime = M.paths(backend, directory)
  local file = io.open(local_path, 'r')
  if file then file:close() else
    local defaults = '# Machine-specific screen settings; ignored by Git.\n'
    defaults = defaults .. '[workspace-to-monitor-force-assignment]\n'
    for workspace=1,8 do defaults = defaults .. ('"%d" = "main"\n'):format(workspace) end
    defaults = defaults .. '"9" = ["secondary", "main"]\n'
    M.write(local_path, defaults, true)
  end
  local content = M.compose(backend, M.read(shared), M.read(local_path))
  local measured = io.open((directory or root .. '/config/aerospace') .. '/sketchybar-gaps.local.toml', 'r')
  if measured then
    local gaps = measured:read('*a'); measured:close()
    local top = assert(gaps:match('\n(outer%.top = [^\n]+)'), 'Invalid measured bar clearance')
    content = content:gsub('outer%.top = [^\n]+', function() return top end, 1)
  end
  local changed = M.write(runtime, content)
  return runtime, changed
end
return M
