return function(win)
  local cursor = vim.api.nvim_win_get_cursor(win)
  return { row = cursor[1] - 1, col = cursor[2] }
end
