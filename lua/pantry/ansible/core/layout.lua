local M = {}

local WIDE = 60
local MAX_WIDTH, MAX_HEIGHT = 88, 22
local LIST_WIDTH, HEAD_HEIGHT = 24, 3
local EDITOR_ROWS = 2

local rect = function(row, col, width, height)
  return { row = row, col = col, width = width, height = height }
end

M.outer = function(editor, max_width, max_height)
  local wide = editor.columns >= WIDE
  local width = math.min(max_width, editor.columns - (wide and 4 or 0))
  local height = math.max(1, math.min(max_height, editor.lines - EDITOR_ROWS - (wide and 2 or 0)))
  local row = math.floor((editor.lines - EDITOR_ROWS - height) / 2)
  local col = math.floor((editor.columns - width) / 2)
  return { wide = wide, row = row, col = col, width = width, height = height }
end

M.place = function(editor)
  local outer = M.outer(editor, MAX_WIDTH, MAX_HEIGHT)
  local wide, row, col, width, height = outer.wide, outer.row, outer.col, outer.width, outer.height
  local list_width = wide and LIST_WIDTH or 0
  local right, right_width = col + list_width, width - list_width
  local output = rect(row + HEAD_HEIGHT, right, right_width, height - HEAD_HEIGHT - 1)
  return {
    wide = wide,
    list = wide and rect(row, col, list_width, height) or output,
    head = rect(row, right, right_width, HEAD_HEIGHT),
    output = output,
    legend = rect(row + height - 1, right, right_width, 1),
  }
end

return M
