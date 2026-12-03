local breakpoints = require("pantry.sticky-context.core.breakpoints")

local M = {}

M.new = function(deps)
  return function(buf, block)
    local placed = deps.sign_getplaced(buf, { group = "dap_breakpoints" })[1]
    return placed and breakpoints.count(placed.signs, block)
  end
end

return M
