return function(configured)
  local measured = require("./sketchybar-gaps")
  for _, screen in ipairs(measured) do
    local match = nil
    for _, row in ipairs(configured) do
      if row.monitorDisplayUUID and string.lower(row.monitorDisplayUUID) == string.lower(screen.monitorDisplayUUID) then
        match = row
        break
      end
    end
    if match then
      match.outerGapTop = screen.outerGapTop
    else
      table.insert(configured, screen)
    end
  end
  return configured
end

