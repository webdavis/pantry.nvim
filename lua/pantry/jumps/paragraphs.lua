local M = {}

local motion = { [1] = "}", [-1] = "{" }

local command = function(direction, count)
  return ("normal! %d%s"):format(count, motion[direction])
end

M.move = function(direction, count)
  vim.cmd(command(direction, count))
end

return M
