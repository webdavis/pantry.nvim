local fold = require("pantry.keytools.core.popup.fold")
local filter = require("pantry.keytools.core.popup.popup_filter")
local header = require("pantry.keytools.core.popup.popup_header")
local legend = require("pantry.keytools.core.popup.popup_legend")
local row_fit = require("pantry.keytools.core.popup.row_fit")
local scroll = require("pantry.keytools.core.popup.popup_scroll")
local sections = require("pantry.keytools.core.popup.popup_sections")
local select = require("pantry.keytools.core.popup.popup_select")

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
    local body, sources = sections.of(rows, look)
    local room = look.room and look.room() - (view.everything and 5 or 4) or #body
    local scrolling = #body > room
    local legend_need = legend.need(look, scrolling, view.everything)
    local width = math.max(MIN, header.need(keys, name, look, view.filter), legend_need)
    local counts = look.groups == false and {}
    for i, row in ipairs(body) do
      local source = sources[i]
      local uses = counts and source and source.uses
      local extra = 0
      if uses then
        local text = uses == 0 and "–" or uses .. "×"
        local colour = uses == 0 and "KeytoolsLegendText" or source.group == "most" and "Special" or "KeytoolsText"
        counts[i] = { text, colour }
        extra = 2 + look.cells(text)
      end
      width = math.max(width, row_fit.width(row, look.cells) + extra + 1)
    end
    width = math.min(width, MAX)
    local chosen = select.of(sources, view.selected)
    local page_wanted = chosen and select.page_showing(chosen.at, view.page or 0, room, #body) or view.page or 0
    local seen, page, top = scroll.of(body, room, page_wanted)
    if counts then
      for i, row in ipairs(seen) do
        local count = counts[top + i]
        if count then
          local room = width - 1 - look.cells(count[1])
          row = row_fit.cut(row, room - 2, look.cells)
          row[#row + 1] = { (" "):rep(room - row_fit.width(row, look.cells)) }
          row[#row + 1] = count
          seen[i] = row
        end
      end
    end
    local shown = { header.of(keys, name, look, width, view.filter), header.rule(width) }
    vim.list_extend(shown, seen)
    vim.list_extend(shown, { header.rule(width) })
    vim.list_extend(shown, legend.of(look, width, scrolling, view.everything))
    return {
      rows = vim.tbl_map(function(row)
        return row_fit.cut(row, width - 1, look.cells)
      end, shown),
      width = width,
      page = page,
      selected = chosen and chosen.selected,
      chosen = chosen and chosen.row,
      line = chosen and 2 + chosen.at - top,
    }
  end

  return layout
end

return M
