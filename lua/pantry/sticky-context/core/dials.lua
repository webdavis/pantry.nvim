local M = {}

local VIEWS = { "everything", "definitions" }

M.new = function(heights, remembered)
  local dials = {}
  local set = {}
  for file, height in pairs(remembered or {}) do
    set[file] = height
  end
  local peeked = {}
  local viewed = {}

  local chosen = function(file, filetype)
    return set[file] or heights[filetype] or heights.default
  end

  dials.height = function(file, filetype)
    return peeked[file] and math.huge or chosen(file, filetype)
  end

  dials.set_heights = function()
    local copy = {}
    for file, height in pairs(set) do
      copy[file] = height
    end
    return copy
  end

  dials.is_peeked = function(file)
    return peeked[file] == true
  end

  dials.peek = function(file)
    peeked[file] = true
  end

  dials.more = function(file, filetype)
    set[file] = chosen(file, filetype) + 1
    return true
  end

  dials.fewer = function(file, filetype)
    local height = chosen(file, filetype)
    if height > 0 then
      set[file] = height - 1
      return true
    end
    return false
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
