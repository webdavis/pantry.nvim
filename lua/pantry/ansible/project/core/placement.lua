local M = {}

local MAX_WIDTH, MAX_HEIGHT, WIDE = 88, 22, 60

M.place = function(columns, lines, count)
  local width = columns >= WIDE and math.min(MAX_WIDTH, columns - 4) or columns
  local room = math.max(3, math.min(MAX_HEIGHT, lines - 2))
  local height = math.min(room, count + 2)
  return {
    width = width,
    height = height,
    row = math.max(0, math.floor((lines - 2 - height) / 2)),
    col = math.floor((columns - width) / 2),
  }
end

M.side = function(width)
  return width >= 80 and "right" or "below"
end

return M
