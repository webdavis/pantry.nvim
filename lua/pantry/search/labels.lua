local hints = require("pantry.search.hints")
local row_of = require("pantry.search.order").row
local status = require("pantry.search.status")

local M = {}

M.room = function(line_width, text_width, wrap, leftcol)
  local used = wrap and (line_width - 1) % text_width + 1 or math.max(line_width - leftcol, 0)
  return text_width - (line_width == 0 and 0 or used) - 1
end

M.eol = function(row, view, opts, room)
  local first = vim.list.bisect(view.matches, { row = row }, { key = row_of })
  local match = view.matches[first]
  if not match or match.row ~= row then
    return nil
  end
  local chunks = {}
  local current = view.matches[view.place.current]
  local count = " " .. status.text(view)
  if opts.position ~= false and current and current.row == row and vim.api.nvim_strwidth(count) <= room then
    table.insert(chunks, { count, "PantrySearchPosition" })
  end
  local hint = opts.hints ~= false and hints.text(first, view.place, view.forward)
  if hint then
    table.insert(chunks, { (chunks[1] and "  " or " ") .. hint, "PantrySearchHint" })
  end
  return chunks[1] and chunks
end

return M
