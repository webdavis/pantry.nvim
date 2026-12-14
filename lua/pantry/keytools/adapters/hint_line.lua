local M = {}

local group

-- The line waits for the command to run, so the command's own output cannot hide it.
M.watch = function(hint_for)
  group = vim.api.nvim_create_augroup("pantry.keytools.hints", { clear = true })
  vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = group,
    pattern = ":",
    callback = function()
      if vim.v.event.abort then
        return
      end
      local command = vim.fn.getcmdline()
      vim.schedule(function()
        local hint = hint_for(command)
        if hint then
          vim.api.nvim_echo({ { ("keytools: %s does this"):format(hint.keys), "Comment" } }, false, {})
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
