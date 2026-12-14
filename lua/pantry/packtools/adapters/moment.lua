local M = {}

local group = "packtools_moment"

local real = {
  started = function()
    return vim.v.vim_did_enter == 1
  end,
  screen = function()
    return #vim.api.nvim_list_uis() > 0
  end,
}

M.stop = function()
  pcall(vim.api.nvim_del_augroup_by_name, group)
end

-- The first SafeState comes just before the first screen is drawn, so the screen is drawn first. nested lets
-- the loads fire ColorScheme and FileType.
M.arm = function(run, probe)
  probe = probe or real
  M.stop()
  if probe.started() or not probe.screen() then
    return run()
  end
  vim.api.nvim_create_augroup(group, {})
  vim.api.nvim_create_autocmd("SafeState", {
    group = group,
    nested = true,
    callback = function()
      M.stop()
      vim.cmd.redraw()
      run()
    end,
  })
end

return M
