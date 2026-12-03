local conflicts = require("pantry.jumps.core.conflicts")

local M = {}

M.find = function(buf, cursor, direction, count)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  return conflicts.target(lines, cursor[1], direction, count)
end

return M
