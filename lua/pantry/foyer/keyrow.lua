local card = require("pantry.foyer.card")
local fit = require("pantry.foyer.fit")

local M = {}

local wrapped = function(pairs_, width)
  local lines, line = {}, nil
  for _, pair in ipairs(pairs_) do
    local item = { card.keycap(pair.key), { " " .. pair.label } }
    if line and card.width(line) + 3 + card.width(item) > width then
      table.insert(lines, line)
      line = nil
    end
    line = line and vim.list_extend(vim.list_extend(line, { { "   " } }), item) or vim.list_extend({ { "  " } }, item)
  end
  table.insert(lines, line)
  return lines
end

M.pins = function(pins, path, width)
  if #pins == 0 then
    return {}
  end
  local label = "Project files in "
  local lines = { { { "  " }, { label .. fit.left(path, width - 2 - #label), "PantryFoyerLabel" } } }
  return vim.list_extend(
    lines,
    wrapped(
      vim.tbl_map(function(pin)
        return { key = pin.key, label = pin.name }
      end, pins),
      width
    )
  )
end

M.actions = function(actions, width)
  return #actions > 0
      and wrapped(
        vim.tbl_map(function(action)
          return { key = action.key, label = action.desc }
        end, actions),
        width
      )
    or {}
end

return M
