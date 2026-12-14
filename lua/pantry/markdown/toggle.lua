local task = require("pantry.markdown.core.task")

local M = {}

M.new = function(api)
  return function()
    local row, col = unpack(api.nvim_win_get_cursor(0))
    local line, target_col = task.toggle(api.nvim_get_current_line(), col)
    api.nvim_set_current_line(line)
    api.nvim_win_set_cursor(0, { row, target_col })
  end
end

return M
