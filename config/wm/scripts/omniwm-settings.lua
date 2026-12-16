-- Seed editable settings; the generator inputs use Luau's plain Lua table syntax.
local M = {}
local uv = require('luv')
local monitor_keys = {
  monitorBarOverrides = true, monitorBorderOverrides = true, monitorDwindleOverrides = true, monitorGapOverrides = true,
  monitorNiriOverrides = true, monitorOrientationOverrides = true, monitors = true, routing = true,
}
local function exists(path)
  local stat, message, code = uv.fs_lstat(path)
  if code == 'ENOENT' then return false end
  assert(stat, message)
  return true
end

local function settings_table(source, name, shared)
  -- OmniWM's AST writer adds this annotation to its otherwise literal settings.
  source = source:gsub('(local%s+[%a_][%w_]*)%s*:%s*OmniWMSettings%s*=', '%1 =')
  local environment = {}
  if shared then
    environment.require = function(path)
      assert(path == './settings.shared.luau', 'Unsupported settings module: ' .. tostring(path))
      return shared
    end
  end
  local value = assert(load(source, '@' .. name, 't', environment))()
  assert(type(value) == 'table', name .. ' must return a table')
  return value
end

local keywords = {}
for word in ('and break do else elseif end false for function if in local nil not or repeat return then true until while continue'):gmatch('%S+') do
  keywords[word] = true
end

local function field_name(key)
  if key:match('^[a-zA-Z_][a-zA-Z0-9_]*$') and not keywords[key] then return key end
  return ('[%q]'):format(key)
end

local function literal(value, indent)
  local kind = type(value)
  if kind == 'string' then return ('%q'):format(value) end
  if kind == 'boolean' then return tostring(value) end
  if kind == 'number' then
    assert(math.abs(value) < math.huge and value == value, 'Settings numbers must be finite')
    local short = tostring(value)
    return tonumber(short) == value and short or ('%.17g'):format(value)
  end
  assert(kind == 'table', 'Invalid settings value: ' .. kind)
  if next(value) == nil then return '{}' end
  local keys = {}
  for key in pairs(value) do keys[#keys+1] = key end
  table.sort(keys)
  local lines = {'{'}
  local nested = indent .. '  '
  for i, key in ipairs(keys) do
    local entry = literal(value[key], nested)
    if type(key) == 'string' then
      entry = field_name(key) .. ' = ' .. entry
    else
      assert(key == i, 'Expected a contiguous list of settings')
    end
    lines[#lines+1] = nested .. entry .. ','
  end
  lines[#lines+1] = indent .. '}'
  return table.concat(lines, '\n')
end

M.literal = literal

local function runtime_source(shared, settings)
  local lines = {'--!strict', 'local shared = require("./settings.shared.luau")', '',
    'local settings: OmniWMSettings = {', '  -- Shared preferences; edit settings.shared.luau.'}
  local keys = {}
  for key in pairs(shared) do
    if key ~= 'workspaces' and not monitor_keys[key] then keys[#keys+1] = key end
  end
  table.sort(keys)
  for _, key in ipairs(keys) do
    local field = field_name(key)
    local reference = field:sub(1, 1) == '[' and 'shared' .. field or 'shared.' .. field
    lines[#lines+1] = '  ' .. field .. ' = ' .. reference .. ','
  end
  lines[#lines+1] = ''
  lines[#lines+1] = '  -- Local screens, routing and workspace state; OmniWM edits these in place.'
  keys = {'workspaces'}
  for key in pairs(monitor_keys) do
    if settings[key] ~= nil then keys[#keys+1] = key end
  end
  table.sort(keys)
  for _, key in ipairs(keys) do
    lines[#lines+1] = '  ' .. field_name(key) .. ' = ' .. literal(settings[key], '  ') .. ','
  end
  lines[#lines+1] = '}'
  lines[#lines+1] = 'return settings'
  return table.concat(lines, '\n') .. '\n'
end

local function apply_overlay(settings, overlay)
  for key, value in pairs(overlay) do
    if key == 'workspaceMonitorAssignments' then
      local workspaces = {}
      for _, ws in ipairs(settings.workspaces) do workspaces[ws.name] = ws end
      for name, assignment in pairs(value) do
        local ws = assert(workspaces[name], 'Unknown workspace assignment: ' .. name)
        if type(assignment) == 'string' then assignment = {type = assignment} end
        local role = assignment.type
        assert(role == 'main' or role == 'secondary' or role == 'tertiary' or
          (role == 'specificDisplay' and type(assignment.output) == 'table' and type(assignment.output.name) == 'string'),
          'Invalid workspace monitor assignment: ' .. name)
        ws.monitorAssignment = assignment
      end
    else
      assert(monitor_keys[key] and type(value) == 'table', 'Only monitor settings belong in monitors.local.luau')
      settings[key] = value
    end
  end
end

local function compose(shared_source, local_settings, current_source)
  local shared = settings_table(shared_source, 'settings.shared.luau')
  local workspaces = {}
  for index, workspace in ipairs(shared.workspaces) do
    local row = {}
    for key, value in pairs(workspace) do row[key] = value end
    workspaces[index] = row
  end
  local settings = {workspaces = workspaces, routing = {arrangements = {}, mode = 'macOS'}}
  for key in pairs(monitor_keys) do
    if key ~= 'routing' and key ~= 'monitors' then settings[key] = {} end
  end
  apply_overlay(settings, settings_table(local_settings, 'monitors.local.luau'))
  if current_source then
    local current = settings_table(current_source, 'settings.luau', shared)
    -- The GUI-edited runtime wins over an older monitors.local.luau seed,
    -- including deliberately empty overrides and current workspace layouts.
    for key in pairs(monitor_keys) do
      if current[key] ~= nil then
        assert(type(current[key]) == 'table', 'Invalid local setting: ' .. key)
        settings[key] = current[key]
      end
    end
    if current.workspaces ~= nil then
      assert(type(current.workspaces) == 'table', 'Invalid local workspaces')
      settings.workspaces = current.workspaces
    end
  end
  return runtime_source(shared, settings)
end

function M.generate(files, directory, rebuild)
  local shared = directory .. '/settings.shared.luau'
  local local_path = directory .. '/monitors.local.luau'
  local runtime = directory .. '/settings.luau'
  local already_seeded = exists(runtime)
  if already_seeded and not rebuild then return runtime, false end
  local source
  if exists(local_path) then source = files.read(local_path)
  else
    source = '-- Machine-specific screen settings; ignored by Git.\nreturn '
      .. literal({workspaceMonitorAssignments = {['7'] = 'secondary', ['8'] = 'secondary', ['9'] = 'secondary'}}, '') .. '\n'
  end
  local current = already_seeded and files.read(runtime) or nil
  local content = compose(files.read(shared), source, current)
  files.write(local_path, source, true)
  return runtime, files.write(runtime, content, not rebuild)
end

return M
