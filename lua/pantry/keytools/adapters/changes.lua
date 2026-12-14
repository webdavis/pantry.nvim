local M = {}

local events = { "VimEnter", "BufEnter", "FileType", "LspAttach", "SourcePost", "CmdlineLeave", "PackChanged", "User" }

local group, waiting

M.watch = function(on_change)
  group = vim.api.nvim_create_augroup("pantry.keytools.changes", { clear = true })
  local watched = group
  vim.api.nvim_create_autocmd(events, {
    group = group,
    callback = function()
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
  group = nil
end

return M
