local marks = require("pantry.keytools.core.values.marks")
local registers = require("pantry.keytools.core.values.registers")
local spelling = require("pantry.keytools.core.values.spelling")
local toggles = require("pantry.keytools.core.values.toggles")

local M = {}

local MENUS = {
  { source = "registers", rows = registers.rows, keys = { n = '"', x = '"', i = "<C-R>", c = "<C-R>" } },
  { source = "marks", rows = marks.rows, keys = { n = "'", x = "'", o = "'" } },
  { source = "marks", rows = marks.rows, keys = { n = "`", x = "`", o = "`" } },
}
local SPELLING = { n = true, x = true }

local menu_of = function(mode, keys)
  for _, menu in ipairs(MENUS) do
    if #keys == 1 and menu.keys[mode] == keys[1] then
      return menu
    end
  end
end

local spelling_at = function(mode, keys)
  return SPELLING[mode] and table.concat(keys) == "z="
end

M.new = function(ports)
  local values, toggled = { prefixes = { { mode = "x", key = "z" } } }, toggles.new(ports.toggles, ports.typed)
  for _, menu in ipairs(MENUS) do
    for mode, key in pairs(menu.keys) do
      values.prefixes[#values.prefixes + 1] = { mode = mode, key = key }
    end
  end

  values.rows = function(mode, keys, rows)
    local menu = menu_of(mode, keys)
    if menu then
      return menu.rows(ports[menu.source]())
    end
    return vim.tbl_map(function(row)
      local value = row.object and ports.taken(row.object) or toggled(keys, row)
      return value and vim.tbl_extend("force", row, { value = value }) or row
    end, rows)
  end

  values.choices = function(mode, keys)
    if spelling_at(mode, keys) then
      return spelling.choices(ports.suggestions(mode))
    end
  end

  values.name = function(mode, keys)
    local menu = menu_of(mode, keys)
    return menu and menu.source or spelling_at(mode, keys) and "spelling" or nil
  end

  return values
end

return M
