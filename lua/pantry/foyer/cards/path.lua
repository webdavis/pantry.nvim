local fit = require("pantry.foyer.fit")

local M = {}

M.segments = function(row, options, room)
  local segments = {}
  local glyph, group = (options.icon or function() end)(row.path)
  if glyph then
    segments = { { glyph .. " ", group } }
    room = room - vim.fn.strdisplaywidth(glyph .. " ")
  end
  local directory, name = fit.path(row.directory, row.name, room)
  return vim.list_extend(segments, { { directory, "PantryFoyerDirectory" }, { name, "PantryFoyerName" } })
end

return M
