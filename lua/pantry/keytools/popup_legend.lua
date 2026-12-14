local row_fit = require("pantry.keytools.row_fit")

local M = {}

local words = function(label)
  local named = function(key, word)
    local shown = label(key)
    return shown == key and word or shown
  end
  return {
    { named("<Esc>", "esc"), "KeytoolsLegendKey" },
    { " close", "KeytoolsLegendText" },
    { "   " },
    { named("<BS>", "backspace"), "KeytoolsLegendKey" },
    { " back", "KeytoolsLegendText" },
  }
end

M.need = function(look)
  return row_fit.width(words(look.label), look.cells) + 2
end

M.of = function(look, width)
  local row = words(look.label)
  table.insert(row, 1, { (" "):rep(1 + math.floor((width - M.need(look)) / 2)) })
  return row
end

return M
