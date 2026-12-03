local row_of = require("pantry.search.order").row

local M = {}

local tick = function(matches, current, first, past)
  if current and current.row >= first and current.row < past then
    return "current"
  end
  local match = matches[vim.list.bisect(matches, { row = first }, { key = row_of })]
  return match and match.row < past and "match"
end

M.cells = function(lines, top, bottom, matches, current, height)
  local cells = {}
  local span = math.max(lines, height)
  for row = 0, height - 1 do
    local first = math.ceil(row * span / height)
    local past = math.ceil((row + 1) * span / height)
    local on_screen = first <= bottom and past > top
    cells[row + 1] = tick(matches, current, first, past) or on_screen and "thumb" or "track"
  end
  return cells
end

M.visible = function(width, height, opts)
  if opts == false then
    return false
  end
  opts = type(opts) == "table" and opts or {}
  return width >= (opts.min_width or 80) and height >= (opts.min_height or 10)
end

return M
