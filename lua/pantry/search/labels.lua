local hints = require("pantry.search.hints")
local row_of = require("pantry.search.order").row
local status = require("pantry.search.status")

local M = {}

M.eol = function(row, view, opts, room)
  local first = vim.list.bisect(view.matches, { row = row }, { key = row_of })
  local match = view.matches[first]
  local matched = match ~= nil and match.row == row
  local current = view.matches[view.place.current]
  local here
  if view.beyond then
    here = row == view.cursor_row
  else
    here = current ~= nil and current.row == row
  end
  if not (matched or here) then
    return nil
  end
  local chunks = {}
  local add = function(text, group)
    local width = vim.api.nvim_strwidth(text)
    if width <= room then
      table.insert(chunks, { text, group })
      room = room - width
    end
  end
  if opts.position ~= false and here then
    add(" " .. status.text(view), "PantrySearchPosition")
  end
  local hint = matched and opts.hints ~= false and hints.text(first, view.place, view.forward)
  if hint then
    add((chunks[1] and "  " or " ") .. hint, "PantrySearchHint")
  end
  return chunks[1] and chunks
end

return M
