local lines = require("pantry.sticky-context.core.lines")

local M = {}

M.add = function(block, line, inside, total)
  return inside + (lines.contains(block, line) and 1 or 0), total + 1
end

M.result = function(inside, total)
  if total > 0 then
    return { inside = inside, total = total }
  end
end

return M
