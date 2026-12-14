local M = {}

local group = "packtools_changes"

-- Without a screen nobody sees a build cut off by the quit, so the quit waits for the builds.
M.listen = function(on, busy)
  local id = vim.api.nvim_create_augroup(group, { clear = true })
  vim.api.nvim_create_autocmd("PackChanged", {
    group = id,
    callback = function(args)
      on({ name = args.data.spec.name, path = args.data.path, kind = args.data.kind })
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = id,
    callback = function()
      while #vim.api.nvim_list_uis() == 0 and busy() do
        vim.wait(60000, function()
          return not busy()
        end)
      end
    end,
  })
end

M.stop = function()
  pcall(vim.api.nvim_del_augroup_by_name, group)
end

return M
