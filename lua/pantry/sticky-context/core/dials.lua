local M = {}

local VIEWS = { "everything", "definitions" }

M.new = function(heights)
  local dials = {}
  local set = {}
  local peeked = {}
  local viewed = {}

  local chosen = function(file, filetype)
    return set[file] or heights[filetype] or heights.default
  end

  dials.height = function(file, filetype)
    return peeked[file] and math.huge or chosen(file, filetype)
  end

  dials.is_peeked = function(file)
    return peeked[file] == true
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

  local turn_view = function(file, steps)
    viewed[file] = ((viewed[file] or 1) - 1 + steps) % #VIEWS + 1
  end

  dials.view = function(file)
    return VIEWS[viewed[file] or 1]
  end

  dials.next_view = function(file)
    turn_view(file, 1)
  end

  dials.previous_view = function(file)
    turn_view(file, -1)
  end

  return dials
end

return M
