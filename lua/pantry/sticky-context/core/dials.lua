local M = {}

M.new = function(heights)
  local dials = {}

  dials.height = function()
    return heights.default
  end

  return dials
end

return M
