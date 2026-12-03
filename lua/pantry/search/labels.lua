local hints = require("pantry.search.hints")
local position = require("pantry.search.position")
local row_of = require("pantry.search.order").row

local M = {}

M.eol = function(row, view, opts)
  local first = vim.list.bisect(view.matches, { row = row }, { key = row_of })
  local match = view.matches[first]
  if not match or match.row ~= row then
    return nil
  end
  local chunks = {}
  local current = view.matches[view.place.current]
  if opts.position ~= false and current and current.row == row then
    table.insert(chunks, { " " .. position.text(view.place.current, #view.matches), "PantrySearchPosition" })
  end
  local hint = opts.hints ~= false and hints.text(first, view.place, view.forward)
  if hint then
    table.insert(chunks, { (chunks[1] and "  " or " ") .. hint, "PantrySearchHint" })
  end
  return chunks[1] and chunks
end

return M
