local M = {}

M.new = function(heights)
  local dials = {}
  local set = {}
  local peeked = {}

  local chosen = function(file, filetype)
    return set[file] or heights[filetype] or heights.default
  end

  dials.height = function(file, filetype)
    return peeked[file] and math.huge or chosen(file, filetype)
  end

  dials.peek = function(file)
    peeked[file] = true
  end

  dials.more = function(file, filetype)
    set[file] = chosen(file, filetype) + 1
  end

  dials.fewer = function(file, filetype)
    set[file] = math.max(chosen(file, filetype) - 1, 0)
  end

  dials.end_peek = function(file)
    peeked[file] = nil
  end

  dials.view = function()
    return "everything"
  end

  return dials
end

return M
