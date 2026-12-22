local M = {}

local WIDE = 60
local MAX_WIDTH, MAX_HEIGHT = 88, 22
local LIST_WIDTH, HEAD_HEIGHT = 24, 3
local EDITOR_ROWS = 2

local MIN_WIDTH, MIN_HEIGHT = 80, 20
local SIDE_FROM, WIDE_SIDE_FROM = 70, 110
local SIDE, WIDE_SIDE = 24, 32
local HEAD, PAD = 2, 1
local CARD_WIDTH, CARD_TOP = 100, 0.15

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

-- The outer rectangle, border included, of a float that takes a share of the editor but not less than 80 by 20.
M.frame = function(editor, share)
  local room = math.max(3, editor.lines - EDITOR_ROWS)
  local width = math.min(editor.columns, math.max(math.floor(editor.columns * share.width), MIN_WIDTH))
  local height = math.min(room, math.max(math.floor(editor.lines * share.height), MIN_HEIGHT))
  return rect(math.floor((room - height) / 2), math.floor((editor.columns - width) / 2), width, height)
end

-- Each pane's window: its row and column are those of its border, its width and height those inside it. The list's
-- left border is the line between the output and the list.
M.view = function(editor, share)
  local frame = M.frame(editor, share)
  local top, left = frame.row + 1, frame.col + 1
  local inner_width, inner_height = frame.width - 2, frame.height - 2
  local side = inner_width >= SIDE_FROM
  local list_width = side and (inner_width >= WIDE_SIDE_FROM and WIDE_SIDE or SIDE) or 0
  local main_width = inner_width - (side and list_width + 1 or 0)
  local col, width = left + PAD, math.max(1, main_width - 2 * PAD)
  local output = rect(top + HEAD + 1, col, width, math.max(1, inner_height - HEAD - 1))
  return {
    frame = frame,
    side = side,
    head = rect(top, col, width, HEAD),
    output = output,
    list = side and rect(top, left + main_width, list_width, inner_height) or output,
  }
end

-- A card is as big as its content, up to 100 columns and the editor's rows. Its top stays put while it fits.
M.card = function(editor, width, height)
  local room = math.max(3, editor.lines - EDITOR_ROWS)
  width = math.max(1, math.min(width, CARD_WIDTH, editor.columns - 2))
  height = math.max(1, math.min(height, room - 2))
  local row = math.max(0, math.min(math.floor(room * CARD_TOP), room - height - 2))
  return rect(row, math.floor((editor.columns - width - 2) / 2), width, height)
end

return M
