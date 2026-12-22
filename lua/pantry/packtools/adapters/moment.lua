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

local at_once = function(run)
  run()
end

-- A trust prompt can reach SafeState before VimEnter. Wait for startup to finish
-- and draw the first screen before scheduling the late plugins.
M.arm = function(run, probe)
  probe = probe or real
  M.stop()
  if probe.started() or not probe.screen() then
    return run(at_once)
  end
  vim.api.nvim_create_augroup(group, {})
  vim.api.nvim_create_autocmd("SafeState", {
    group = group,
    nested = true,
    callback = function(event)
      if not probe.started() then
        return
      end
      vim.api.nvim_del_autocmd(event.id)
      vim.cmd.redraw()
      run(vim.schedule)
    end,
  })
end

return M
