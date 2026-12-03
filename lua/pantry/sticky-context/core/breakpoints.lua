local lines = require("pantry.sticky-context.core.lines")

local M = {}

M.count = function(signs, block)
  local count = 0
  for _, sign in ipairs(signs) do
    if lines.contains(block, sign.lnum) then
      count = count + 1
    end
  end
  return count
end

return M
