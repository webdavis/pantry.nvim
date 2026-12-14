local M = {}

local group = "packtools_triggers"

M.once = function(when, run)
  local id
  id = vim.api.nvim_create_autocmd(when.event, {
    group = vim.api.nvim_create_augroup(group, { clear = false }),
    pattern = when.pattern,
    nested = true,
    callback = function()
      vim.api.nvim_del_autocmd(id)
      run()
    end,
  })
end

M.clear = function()
  vim.api.nvim_create_augroup(group, { clear = true })
end

return M
