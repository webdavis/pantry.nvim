local M = {}

local can_switch = function(win)
  return vim.api.nvim_win_get_config(win).relative == "" and not vim.wo[win].winfixbuf
end

local is_work = function(win)
  local buf = vim.api.nvim_win_get_buf(win)
  return vim.bo[buf].buftype == "" or vim.b[buf].pantry_foyer ~= nil
end

-- A sidebar or a list keeps its own buffer, so only the window you are in may hold one.
M.find = function()
  local here = vim.api.nvim_get_current_win()
  if can_switch(here) then
    return here
  end
  local last = vim.fn.win_getid(vim.fn.winnr("#"))
  for _, win in ipairs(vim.list_extend({ last }, vim.api.nvim_tabpage_list_wins(0))) do
    if win ~= 0 and can_switch(win) and is_work(win) then
      return win
    end
  end
end

return M
