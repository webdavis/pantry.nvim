local row_of = require("pantry.search.order").row

local M = {}

M.text = function(matches, first, last)
  local from = vim.list.bisect(matches, { row = first }, { key = row_of })
  local past = vim.list.bisect(matches, { row = last }, { key = row_of, bound = "upper" })
  local hidden = past - from
  if hidden > 0 then
    return hidden == 1 and "1 match" or hidden .. " matches"
  end
end

M.closed = function(win, top, bottom)
  return vim.api.nvim_win_call(win, function()
    local closed, row = {}, top
    while row <= bottom do
      local last = vim.fn.foldclosedend(row + 1)
      if last > 0 then
        closed[row] = last - 1
      end
      row = math.max(last, row + 1)
    end
    return closed
  end)
end

return M
