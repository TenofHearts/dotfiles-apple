-- Waybar-matched status badges shared by the mode and workspace layout items.
local sbar = require('sketchybar')
local theme = require('plugins.theme')
local util = require('plugins.util')
local M = {}

function M.title_case(value)
  if type(value) ~= 'string' or value == '' then return '' end
  return (value:lower():gsub('^%l', string.upper))
end

function M.add(name, properties)
  local config = {
    position='left',
    padding_left=8,
    padding_right=0,
    icon={drawing=false},
    label={
      string='',
      font='Hack Nerd Font:Bold:11.0',
      color=theme.status_badge_text,
      padding_left=6,
      padding_right=6,
    },
    background={
      drawing=true,
      color=theme.status_badge,
      height=20,
      corner_radius=3,
    },
  }
  for key, value in pairs(properties or {}) do
    if type(value) == 'table' and type(config[key]) == 'table' then
      for k, v in pairs(value) do config[key][k] = v end
    else
      config[key] = value
    end
  end
  return sbar.add('item', name, config)
end

function M.set_mode(item, value)
  local current = (type(value) == 'string' and value ~= '') and value:lower() or 'main'
  util.set(item, {
    label={
      string=M.title_case(current),
      color=current == 'main' and theme.status_badge_text or theme.mode,
    },
  })
end

function M.set_layout(item, value)
  local text = M.title_case(value)
  util.set(item, {
    drawing=text ~= '',
    label={string=text, color=theme.status_badge_text},
  })
end

return M
