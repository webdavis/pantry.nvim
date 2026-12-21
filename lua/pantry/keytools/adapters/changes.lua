local M = {}

local events = { "VimEnter", "BufEnter", "FileType", "LspAttach", "SourcePost", "CmdlineLeave", "PackChanged", "User" }

local QUIET_MS = 50

local group, waiting, timer

M.watch = function(on_change, on_settled)
  group = vim.api.nvim_create_augroup("pantry.keytools.changes", { clear = true })
  local watched = group
  timer = timer or vim.uv.new_timer()
  local settled = vim.schedule_wrap(function()
    if group == watched then
      on_settled()
    end
  end)
  vim.api.nvim_create_autocmd(events, {
    group = group,
    callback = function()
      if on_settled then
        timer:start(QUIET_MS, 0, settled)
      end
      if waiting then
        return
      end
      waiting = true
      vim.schedule(function()
        waiting = false
        if group == watched then
          on_change()
        end
      end)
    end,
  })
end

M.stop = function()
  if group then
    vim.api.nvim_del_augroup_by_id(group)
  end
  if timer then
    timer:stop()
  end
  group = nil
end

return M
