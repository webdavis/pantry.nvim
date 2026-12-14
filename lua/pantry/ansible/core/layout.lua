local M = {}

local WIDE = 60
local MAX_WIDTH, MAX_HEIGHT = 88, 22
local HEAD_HEIGHT = 3
local EDITOR_ROWS = 2

local rect = function(row, col, width, height)
  return { row = row, col = col, width = width, height = height }
end

M.place = function(editor)
  local wide = editor.columns >= WIDE
  local width = math.min(MAX_WIDTH, editor.columns - (wide and 4 or 0))
  local height = math.min(MAX_HEIGHT, editor.lines - EDITOR_ROWS - (wide and 2 or 0))
  local row = math.floor((editor.lines - EDITOR_ROWS - height) / 2)
  local col = math.floor((editor.columns - width) / 2)
  return {
    head = rect(row, col, width, HEAD_HEIGHT),
    output = rect(row + HEAD_HEIGHT, col, width, height - HEAD_HEIGHT - 1),
    legend = rect(row + height - 1, col, width, 1),
  }
end

return M
