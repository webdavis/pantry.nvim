local M = {}

M.new = function(heights)
  local dials = {}

  dials.height = function(_, filetype)
    return heights[filetype] or heights.default
  end

  return dials
end

return M
