local M = {}

-- Neovim refuses to close its only tab, so `source` gets a tab of its own first.
M.close = function(tab, source)
  if #vim.api.nvim_list_tabpages() == 1 then
    vim.cmd.tabnew()
    if vim.api.nvim_buf_is_valid(source) then
      vim.bo.bufhidden = "wipe"
      vim.api.nvim_win_set_buf(0, source)
    end
  end
  vim.cmd.tabclose(vim.api.nvim_tabpage_get_number(tab))
end

return M
