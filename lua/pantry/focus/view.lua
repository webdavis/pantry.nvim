local ranges = require("pantry.focus.ranges")

local M = {}

M.new = function(read_chain)
  local view = {}
  local levels = {}
  local lit = {}

  local find = function(win, buf, delta)
    local row = vim.api.nvim_win_get_cursor(win)[1] - 1
    local chain, start = read_chain(buf, row)
    local range, level = ranges.select(chain, start, levels[buf], delta)
    levels[buf] = level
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

  view.refresh = function(win, delta)
    local buf = vim.api.nvim_win_get_buf(win)
    if delta then
      find(win, buf, delta)
      buf = vim.api.nvim_win_get_buf(win)
    end
    local range = find(win, buf)
    local old = lit[win]
    lit[win] = range
    local changed = ranges.changed(old, range)
    if changed then
      vim.api.nvim__redraw({ win = win, valid = false })
    end
    return changed
  end

  return view
end

return M
