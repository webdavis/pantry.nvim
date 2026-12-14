local M = {}

local group = "packtools_triggers"

M.once = function(when, run)
  local id
  id = vim.api.nvim_create_autocmd(when.event, {
    group = vim.api.nvim_create_augroup(group, { clear = false }),
    pattern = when.pattern,
    nested = true,
    callback = function(args)
      vim.api.nvim_del_autocmd(id)
      run({ event = args.event, buf = args.buf })
    end,
  })
end

M.clear = function()
  pcall(vim.api.nvim_del_augroup_by_name, group)
end

return M
