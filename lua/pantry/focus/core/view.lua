local ranges = require("pantry.focus.core.ranges")

local M = {}

M.new = function(read, moved)
  local view = {}
  local levels = {}
  local lit = {}

  local select = function(win, buf, delta)
    local chain, start = read.window(win, buf)
    local range, level = ranges.select(chain, start, levels[buf], delta)
    if delta then
      levels[buf] = level
    end
    return range
  end

  local find = function(win, buf)
    local range = select(win, buf)
    return { buf = buf, first = range.first, last = range.last, place = read.place(win, buf) }
  end

  view.reset = function()
    levels, lit = {}, {}
  end

  view.range = function(win, buf)
    local old = lit[win]
    if not old or old.buf ~= buf or old.place ~= read.place(win, buf) then
      lit[win] = find(win, buf)
      if old and ranges.changed(old, lit[win]) then
        moved(win)
      end
    end
    return lit[win]
  end

  view.step = function(win, buf, delta)
    select(win, buf, delta)
  end

  view.refresh = function(win, buf)
    local range = find(win, buf)
    local old = lit[win]
    lit[win] = range
    return ranges.changed(old, range)
  end

  return view
end

return M
