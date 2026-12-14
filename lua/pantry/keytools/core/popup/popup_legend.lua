local row_fit = require("pantry.keytools.core.popup.row_fit")

local M = {}

local words = function(label, scrolling)
  local named = function(key, word)
    local shown = label(key)
    return shown == key and word or shown
  end
  local row = {
    { named("<Esc>", "esc"), "KeytoolsLegendKey" },
    { " close", "KeytoolsLegendText" },
    { "   " },
    { named("<BS>", "backspace"), "KeytoolsLegendKey" },
    { " back", "KeytoolsLegendText" },
    { "   " },
    { "/", "KeytoolsLegendKey" },
    { " filter", "KeytoolsLegendText" },
  }
  if scrolling then
    vim.list_extend(row, {
      { "   " },
      { label("<C-d>") .. "/" .. label("<C-u>"), "KeytoolsLegendKey" },
      { " scroll", "KeytoolsLegendText" },
    })
  end
  return row
end

M.need = function(look, scrolling)
  return row_fit.width(words(look.label, scrolling), look.cells) + 2
end

M.of = function(look, width, scrolling)
  local row = words(look.label, scrolling)
  table.insert(row, 1, { (" "):rep(1 + math.floor((width - M.need(look, scrolling)) / 2)) })
  return row
end

return M
