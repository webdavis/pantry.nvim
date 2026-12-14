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
  vim.api.nvim_create_augroup(group, { clear = true })
end

M.arm = function(run, probe)
  probe = probe or real
  M.stop()
  if probe.started() or not probe.screen() then
    return run()
  end
  vim.api.nvim_create_autocmd("SafeState", {
    group = group,
    once = true,
    nested = true,
    callback = function()
      M.stop()
      run()
    end,
  })
end

return M
