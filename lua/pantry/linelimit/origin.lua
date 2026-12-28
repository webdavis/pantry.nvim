local M = {}

local siblings = function(win)
  local find
  find = function(node)
    if node[1] == "leaf" then
      return nil
    end
    for index, child in ipairs(node[2]) do
      if child[1] == "leaf" and child[2] == win then
        return node[2][index - 1], node[2][index + 1]
      end
      local before, after = find(child)
      if before or after then
        return before, after
      end
    end
  end
  return find(vim.fn.winlayout())
end

local beside = function(win)
  local before, after = siblings(win)
  for _, node in pairs({ before, after }) do
    if node[1] == "leaf" then
      return node[2]
    end
  end
end

-- Calls `opened` with the window that Neovim copied the options of a new window from, and the new window.
M.watch = function(group, opened)
  local current, split_from = vim.api.nvim_get_current_win(), nil

  -- `nvim_win_call` can split another window and come back without an event, so look again once it is done.
  local settle = function()
    vim.schedule(function()
      current, split_from = vim.api.nvim_get_current_win(), nil
    end)
  end

  vim.api.nvim_create_autocmd({ "WinNewPre", "WinLeave" }, {
    group = group,
    callback = function()
      split_from = vim.api.nvim_get_current_win()
      settle()
    end,
  })
  vim.api.nvim_create_autocmd("WinEnter", {
    group = group,
    callback = function()
      current, split_from = vim.api.nvim_get_current_win(), nil
      settle()
    end,
  })
  vim.api.nvim_create_autocmd("WinNew", {
    group = group,
    callback = function()
      local new = vim.api.nvim_get_current_win()
      local is_float = vim.api.nvim_win_get_config(new).relative ~= ""
      -- Only `nvim_open_win` splits a window that is not the current one, and it sends no event before WinNew.
      local from = split_from or not is_float and beside(new) or current
      split_from = nil
      if vim.api.nvim_win_is_valid(from) then
        opened(from, new)
      end
    end,
  })
end

return M
