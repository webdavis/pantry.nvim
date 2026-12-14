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

local next_turn = function(run)
  vim.schedule(function()
    if pcall(vim.api.nvim_get_autocmds, { group = group }) then
      run()
    end
  end)
end

-- The first SafeState comes just before the first screen is drawn, so the screen is drawn first. nested lets
-- the loads fire ColorScheme and FileType. With a screen, each turn of the event loop loads one plugin, so keys
-- typed meanwhile are handled between two loads.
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
    once = true,
    callback = function()
      vim.cmd.redraw()
      run(next_turn)
    end,
  })
end

return M
