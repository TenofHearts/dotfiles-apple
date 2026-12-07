-- Atomic file writes and window-manager configuration paths.
local M = {}
local uv = require('luv')
local source = assert(uv.fs_realpath(debug.getinfo(1, 'S').source:sub(2)))
local root = assert(source:match('^(.*)/config/sketchybar/plugins/wm/config.lua$'))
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
      directory .. '/settings.luau', directory .. '/sketchybar-gaps.luau'
  end
  assert(backend == 'aerospace', 'Unknown window manager')
  return directory .. '/aerospace.shared.toml', directory .. '/monitors.local.toml', directory .. '/aerospace.toml'
end
return M
