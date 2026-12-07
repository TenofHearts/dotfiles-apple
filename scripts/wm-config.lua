#!/usr/bin/env lua
local tree = os.getenv('DOTFILES_LUA_TREE') or os.getenv('HOME') .. '/.local/share/dotfiles-lua'
package.cpath = tree .. '/lib/lua/5.5/?.so;' .. package.cpath
local uv = require('luv')
local script = assert(uv.fs_realpath(arg[0]))
local root = assert(script:match('^(.*)/scripts/wm%-config.lua$'))
local config = dofile(root .. '/scripts/wm-settings.lua')
local backend = arg[1] or 'all'
assert(backend == 'all' or backend == 'aerospace' or backend == 'omniwm', 'Expected aerospace, omniwm, or all')
if arg[2] == '--bar-gaps' then
  assert(backend == 'aerospace', '--bar-gaps applies only to AeroSpace')
  if not config.set_bar_gaps({table.unpack(arg, 3)}) then os.exit(0) end
else
  assert(not arg[2] or arg[2] == '--rebuild', 'Expected --rebuild or no second argument')
  assert(not arg[3], 'Too many arguments')
end
for _, name in ipairs(backend == 'all' and {'aerospace', 'omniwm'} or {backend}) do
  local path = config.generate(name, nil, arg[2] == '--rebuild')
  print(path)
end
