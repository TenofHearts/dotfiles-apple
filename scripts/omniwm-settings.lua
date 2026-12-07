-- Seed editable settings; the generator inputs use Luau's plain Lua table syntax.
local M = {}
local uv = require('luv')
local monitor_keys = {
  monitorBarOverrides = true, monitorDwindleOverrides = true, monitorGapOverrides = true,
  monitorNiriOverrides = true, monitorOrientationOverrides = true, monitors = true, routing = true,
}
local function exists(path)
  local stat, message, code = uv.fs_lstat(path)
  if code == 'ENOENT' then return false end
  assert(stat, message)
  return true
end

local function settings_table(source, name)
  local value = assert(load(source, '@' .. name, 't', {}))()
  assert(type(value) == 'table', name .. ' must return a table')
  return value
end

-- Keep the settings table literal so changing a preference in OmniWM edits that
-- field in place. Only the measured gap list is a formula in the Settings UI.
local measured_gaps = 'local withSketchyBarGaps = require("./gaps")\n\n'

local keywords = {}
for word in ('and break do else elseif end false for function if in local nil not or repeat return then true until while continue'):gmatch('%S+') do
  keywords[word] = true
end

local function field_name(key)
  if key:match('^[a-zA-Z_][a-zA-Z0-9_]*$') and not keywords[key] then return key end
  return ('[%q]'):format(key)
end

local function literal(value, indent, measure)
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
      if measure and key == 'monitorGapOverrides' then entry = 'withSketchyBarGaps(' .. entry .. ')' end
      entry = field_name(key) .. ' = ' .. entry
    else
      assert(key == i, 'Expected a contiguous list of settings')
    end
    lines[#lines+1] = nested .. entry .. ','
  end
  lines[#lines+1] = indent .. '}'
  return table.concat(lines, '\n')
end

local function runtime_source(settings)
  settings.monitorGapOverrides = settings.monitorGapOverrides or {}
  return '-- Seeded from shared/local settings. OmniWM saves GUI and CLI edits here.\n'
    .. measured_gaps .. 'return ' .. literal(settings, '', true) .. '\n'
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

function M.compose(shared, local_settings)
  local settings = settings_table(shared, 'settings.shared.luau')
  apply_overlay(settings, settings_table(local_settings, 'monitors.local.luau'))
  return runtime_source(settings)
end

function M.generate(files, directory, rebuild)
  local shared, local_path, runtime, measured = files.paths('omniwm', directory)
  files.write(measured, '-- Written by SketchyBar from current display measurements.\nreturn {}\n', true)
  if exists(runtime) and not rebuild then return runtime, false end
  local source
  if exists(local_path) then source = files.read(local_path)
  else
    source = '-- Machine-specific screen settings; ignored by Git.\nreturn '
      .. literal({workspaceMonitorAssignments = {['7'] = 'secondary', ['8'] = 'secondary', ['9'] = 'secondary'}}, '') .. '\n'
  end
  local content = M.compose(files.read(shared), source)
  files.write(local_path, source, true)
  return runtime, files.write(runtime, content, not rebuild)
end

return M
