local M = {}

local ROWS = 8
local LINES = 4

M.is = function(height)
  return height < ROWS
end

-- Wrapped text above the cursor gives the header more room on one line and less on the next. In a
-- short window the header takes the least room of the last few lines the cursor was on, so that it
-- does not grow and shrink on every line.
M.new = function()
  local visits = {}
  local short_window = {}

  short_window.forget = function(win)
    visits[win] = nil
  end

  short_window.steady_room = function(win, line, room)
    local last = visits[win]
    if not last or math.abs(line - last[#last].line) > 1 then
      last = {}
      visits[win] = last
    end
    if #last > 0 and last[#last].line == line then
      last[#last].room = room
    else
      last[#last + 1] = { line = line, room = room }
    end
    if #last > LINES then
      table.remove(last, 1)
    end
    for _, visit in ipairs(last) do
      room = math.min(room, visit.room)
    end
    return room
  end

  return short_window
end

return M
