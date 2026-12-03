local M = {}

M.new = function(heights)
  local dials = {}
  local set = {}

  dials.height = function(file, filetype)
    return set[file] or heights[filetype] or heights.default
  end

  dials.more = function(file, filetype)
    set[file] = dials.height(file, filetype) + 1
  end

  dials.fewer = function(file, filetype)
    set[file] = math.max(dials.height(file, filetype) - 1, 0)
  end

  return dials
end

return M
