local row_of = require("pantry.search.order").row

local M = {}

M.marks = function(row, view, length)
  local marks = {}
  local index = vim.list.bisect(view.matches, { row = row }, { key = row_of })
  while view.matches[index] and view.matches[index].row == row do
    local text = index == view.place.current and ("%d/%d"):format(index, #view.matches) or tostring(index)
    local col = view.matches[index].end_col
    table.insert(marks, { col = col, text = text, eol = length and col >= length or nil })
    index = index + 1
  end
  return marks
end

return M
