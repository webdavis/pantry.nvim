local fold = require("pantry.keytools.fold")
local header = require("pantry.keytools.popup_header")
local legend = require("pantry.keytools.popup_legend")
local row_fit = require("pantry.keytools.row_fit")
local sections = require("pantry.keytools.popup_sections")

local M = {}

local MIN, MAX = 30, 44

local without_owner = function(text)
  local name, rest = text:match("^(.-): (.*)$")
  local words = name and name:gsub(" %b()$", "", 1)
  if words and words:match("^%w[%w%-_ ]*$") and not words:find("  ") and name:sub(-1) ~= " " then
    return rest
  end
  return text
end

local owners_removed = function(rows)
  return vim.tbl_map(function(row)
    return row.desc and vim.tbl_extend("force", row, { desc = without_owner(row.desc) }) or row
  end, rows)
end

M.new = function(look)
  local layout = {}

  layout.of = function(rows, keys, name)
    rows = fold.rows(owners_removed(rows))
    local shown = { header.of(keys, name and without_owner(name), look.label), {} }
    vim.list_extend(shown, sections.of(rows, look))
    vim.list_extend(shown, { {}, legend.of(look.label) })
    local width = MIN
    for _, row in ipairs(shown) do
      width = math.max(width, row_fit.width(row, look.cells) + 1)
    end
    width = math.min(width, MAX)
    return {
      rows = vim.tbl_map(function(row)
        return row_fit.cut(row, width - 1, look.cells)
      end, shown),
      width = width,
    }
  end

  return layout
end

return M
