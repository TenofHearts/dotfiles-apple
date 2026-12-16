#!/usr/bin/env lua
local tree = os.getenv('DOTFILES_LUA_TREE') or os.getenv('HOME') .. '/.local/share/dotfiles-lua'
package.cpath = tree .. '/lib/lua/5.5/?.so;' .. package.cpath
package.path = tree .. '/share/lua/5.5/?.lua;' .. package.path
local uv = require('luv')
local script = assert(uv.fs_realpath(arg[0]))
local root = assert(script:match('^(.*)/config/wm/scripts/wm%-config.lua$'))
local config = dofile(root .. '/config/wm/scripts/wm-settings.lua')
local backend = arg[1] or 'all'
assert(backend == 'all' or backend == 'aerospace' or backend == 'omniwm', 'Expected aerospace, omniwm, or all')
assert(not arg[3], 'Too many arguments')
if arg[2] == '--sync-displays' then
  assert(backend ~= 'all')
  dofile(root .. '/config/wm/scripts/sync-displays.lua')(root, config, backend)
  return
end
assert(not arg[2] or arg[2] == '--rebuild', 'Expected --sync-displays, --rebuild or no second argument')
for _, name in ipairs(backend == 'all' and {'aerospace', 'omniwm'} or {backend}) do
  local path = config.generate(name, arg[2] == '--rebuild')
  print(path)
end
