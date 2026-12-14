local ranges = require("pantry.focus.core.ranges")

local M = {}

M.new = function(read_window)
  local view = {}
  local levels = {}
  local lit = {}

  local select = function(win, buf, delta)
    local chain, start = read_window(win, buf)
    local range, level = ranges.select(chain, start, levels[buf], delta)
    levels[buf] = level
    return range
  end

  local find = function(win, buf)
    local range = select(win, buf)
    return { buf = buf, first = range.first, last = range.last }
  end

  view.reset = function()
    levels, lit = {}, {}
  end

  view.range = function(win, buf)
    if not lit[win] or lit[win].buf ~= buf then
      lit[win] = find(win, buf)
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
