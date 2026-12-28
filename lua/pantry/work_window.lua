local M = {}

local is_float = function(win)
  return vim.api.nvim_win_get_config(win).relative ~= ""
end

-- Call it when the cursor enters a window. `nvim_win_call` also makes a window current for a moment,
-- so asking for the current window cannot tell that the cursor is in it.
M.enter = function()
  if is_float(0) then
    vim.w.pantry_entered = true
  end
end

local waiting = {}

-- An event that is switched off hides that the cursor entered a window. It is there for certain once
-- the main loop runs again, for `nvim_win_call` is over by then.
local enter_soon = function(win)
  if not waiting[win] then
    waiting[win] = true
    vim.schedule(function()
      waiting[win] = nil
      if vim.api.nvim_get_current_win() == win then
        M.enter()
        vim.api.nvim__redraw({ win = win, valid = false })
      end
    end)
  end
end

-- Tells a window that you work in from one that only shows something. Every split counts. A float
-- counts when it shows a file and the cursor has been in it, as when a plugin zooms a split.
-- Until the cursor enters it, a float with a file is a preview.
M.is = function(win)
  if not is_float(win) then
    return true
  end
  local shows_file = vim.bo[vim.api.nvim_win_get_buf(win)].buftype == ""
  if not (shows_file and vim.api.nvim_win_get_config(win).focusable) then
    return false
  end
  if not vim.w[win].pantry_entered and win == vim.api.nvim_get_current_win() then
    enter_soon(win)
  end
  return vim.w[win].pantry_entered == true
end

return M
