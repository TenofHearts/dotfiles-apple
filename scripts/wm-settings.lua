local M = {}
local uv = require('luv')
local source = assert(uv.fs_realpath(debug.getinfo(1, 'S').source:sub(2)))
local root = assert(source:match('^(.*)/scripts/wm%-settings.lua$'))
local files = dofile(root .. '/config/sketchybar/plugins/wm/config.lua')
local omniwm = dofile(root .. '/scripts/omniwm-settings.lua')
M.paths, M.read, M.write = files.paths, files.read, files.write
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
  local changed = M.write(runtime, M.compose(backend, M.read(shared), M.read(local_path)))
  return runtime, changed
end
return M
