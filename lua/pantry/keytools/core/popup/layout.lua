local fold = require("pantry.keytools.core.popup.fold")
local filter = require("pantry.keytools.core.popup.popup_filter")
local header = require("pantry.keytools.core.popup.popup_header")
local legend = require("pantry.keytools.core.popup.popup_legend")
local row_fit = require("pantry.keytools.core.popup.row_fit")
local scroll = require("pantry.keytools.core.popup.popup_scroll")
local sections = require("pantry.keytools.core.popup.popup_sections")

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

  layout.of = function(rows, keys, name, view)
    view = view or { page = 0 }
    rows = fold.rows(filter.of(owners_removed(rows), view.filter))
    name = name and without_owner(name)
    name = view.sticky and (name and "↻ " .. name or "↻") or name
    local body = sections.of(rows, look)
    local room = look.room and look.room() - 4 or #body
    local scrolling = #body > room
    local width = math.max(MIN, header.need(keys, name, look, view.filter), legend.need(look, scrolling))
    for _, row in ipairs(body) do
      width = math.max(width, row_fit.width(row, look.cells) + 1)
    end
    width = math.min(width, MAX)
    local seen, page = scroll.of(body, room, view.page or 0)
    local shown = { header.of(keys, name, look, width, view.filter), header.rule(width) }
    vim.list_extend(shown, seen)
    vim.list_extend(shown, { header.rule(width), legend.of(look, width, scrolling) })
    return {
      rows = vim.tbl_map(function(row)
        return row_fit.cut(row, width - 1, look.cells)
      end, shown),
      width = width,
      page = page,
    }
  end

  return layout
end

return M
