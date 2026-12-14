local entries_of = require("pantry.keytools.core.menu.entries")
local every_key = require("pantry.keytools.core.menu.every_key")
local menu_rows = require("pantry.keytools.core.menu.menu_rows")
local names_of = require("pantry.keytools.core.menu.names")

local M = {}

local OBJECTS = { i = true, a = true }

local with_objects = function(rows, entries)
  for _, row in ipairs(rows) do
    local mapping = row.kind == "mapping" and entries_of.find(entries, row.key).mapping
    row.object = mapping and mapping.mode == "o" and mapping or nil
  end
end

M.new = function(ports)
  local named = names_of.new(ports.groups or {}, ports.icons or {})

  return function(level)
    local keys, after_operator = level.keys, level.after_operator
    if #keys == 0 and level.view.filter then
      return every_key.rows(level.follow)
    end
    local rows =
      named(keys, menu_rows.of(keys, level.entries, level.follow, ports.usage, ports.order, level.everything))
    if after_operator and #keys == after_operator + 1 and OBJECTS[keys[#keys]] then
      with_objects(rows, level.entries)
    end
    return rows
  end
end

return M
