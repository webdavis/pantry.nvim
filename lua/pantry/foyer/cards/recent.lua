local card = require("pantry.foyer.card")
local path = require("pantry.foyer.cards.path")

local M = {}

M.card = function(model, options, width)
  if #model.recent == 0 then
    return nil
  end
  local entries = {}
  for _, row in ipairs(model.recent) do
    table.insert(entries, { label = row.label, row = row, left = path.segments(row, options, card.room(width, {})) })
  end
  return { title = "Recent in this project", entries = entries }
end

return M
