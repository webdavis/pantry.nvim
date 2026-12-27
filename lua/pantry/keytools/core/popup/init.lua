local colour_mix = require("pantry.keytools.core.popup.colour_mix")
local label = require("pantry.keytools.core.popup.label")
local layout = require("pantry.keytools.core.popup.layout")

local M = {}

M.mix = colour_mix.mix
M.fades = require("pantry.keytools.core.popup.fades")

M.layout = function(look)
  return layout.new({ cells = look.cells, label = label.new(look.symbols), room = look.room, groups = look.groups })
end

return M
