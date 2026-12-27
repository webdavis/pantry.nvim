local M = {}

-- Calls `changed` for a window whose `view_of` differs after a redraw from what it was when the
-- header was drawn. It finds the changes that raise no autocommand, such as an opened fold.
M.new = function(deps)
  local drawn = {}
  local waiting = false
  local redraws = {}

  redraws.remember = function(win, first_line)
    drawn[win] = { first_line = first_line, view = deps.view_of(win, first_line) }
  end

  redraws.forget = function(win)
    drawn[win] = nil
  end

  redraws.clear = function()
    drawn = {}
  end

  local check = function()
    waiting = false
    for _, win in ipairs(deps.windows()) do
      local last = drawn[win]
      if last and deps.view_of(win, last.first_line) ~= last.view then
        deps.changed(win)
      end
    end
  end

  redraws.on_redraw = function()
    if not waiting then
      waiting = true
      deps.schedule(check)
    end
  end

  return redraws
end

return M
