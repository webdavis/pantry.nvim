local M = {}

local armed = 0

M.once = function(when, run)
  armed = armed + 1
  local group = vim.api.nvim_create_augroup("packtools_trigger_" .. armed, {})
  vim.api.nvim_create_autocmd(when.event, {
    group = group,
    pattern = when.pattern,
    nested = true,
    callback = function()
      vim.api.nvim_del_augroup_by_id(group)
      run()
    end,
  })
end

return M
