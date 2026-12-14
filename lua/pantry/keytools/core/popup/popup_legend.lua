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

local choosing = function(label)
  return {
    { label("<C-n>") .. "/" .. label("<C-p>"), "KeytoolsLegendKey" },
    { " select", "KeytoolsLegendText" },
    { "   " },
    { label("<CR>"), "KeytoolsLegendKey" },
    { " run", "KeytoolsLegendText" },
    { "   " },
    { label("<C-]>"), "KeytoolsLegendKey" },
    { " go to", "KeytoolsLegendText" },
  }
end

local rows_of = function(look, scrolling, everything)
  return { words(look.label, scrolling), everything and choosing(look.label) or nil }
end

M.need = function(look, scrolling, everything)
  local need = 0
  for _, row in ipairs(rows_of(look, scrolling, everything)) do
    need = math.max(need, row_fit.width(row, look.cells) + 2)
  end
  return need
end

M.of = function(look, width, scrolling, everything)
  local rows = rows_of(look, scrolling, everything)
  for _, row in ipairs(rows) do
    table.insert(row, 1, { (" "):rep(1 + math.floor((width - row_fit.width(row, look.cells) - 2) / 2)) })
  end
  return rows
end

return M
