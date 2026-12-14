local M = {}

local group

M.watch = function(on_exit)
  group = vim.api.nvim_create_augroup("pantry.keytools.exit", { clear = true })
  vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = on_exit })
end

M.stop = function()
  if group then
    vim.api.nvim_del_augroup_by_id(group)
  end
  group = nil
end

return M
