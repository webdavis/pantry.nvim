local M = {}

local group = "packtools_changes"

M.listen = function(on)
  vim.api.nvim_create_autocmd("PackChanged", {
    group = vim.api.nvim_create_augroup(group, { clear = true }),
    callback = function(args)
      on({ name = args.data.spec.name, path = args.data.path, kind = args.data.kind })
    end,
  })
end

M.stop = function()
  pcall(vim.api.nvim_del_augroup_by_name, group)
end

return M
