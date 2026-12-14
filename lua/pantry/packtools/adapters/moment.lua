local M = {}

local group = "packtools_moment"

local real = {
  started = function()
    return vim.v.vim_did_enter == 1
  end,
  screen = function()
    return #vim.api.nvim_list_uis() > 0
  end,
  waiting = function()
    return vim.fn.getchar(1) ~= 0 or vim.fn.execute("messages") ~= ""
  end,
}

M.stop = function()
  pcall(vim.api.nvim_del_augroup_by_name, group)
end

M.arm = function(run, probe)
  probe = probe or real
  M.stop()
  if probe.started() or not probe.screen() then
    return run()
  end
  local once = function()
    M.stop()
    run()
  end
  vim.api.nvim_create_augroup(group, {})
  vim.api.nvim_create_autocmd("UIEnter", {
    group = group,
    nested = true,
    callback = function()
      if probe.waiting() then
        once()
      end
    end,
  })
  vim.api.nvim_create_autocmd("SafeState", { group = group, nested = true, callback = once })
end

return M
