local buffers = require("pantry.autoreload.buffers")

local M = {}

local snapshot = function(buf)
  if vim.api.nvim_buf_is_loaded(buf) and buffers.file_path(buf) then
    return vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  end
end

---@param on_reload fun(buf: integer, old: string[], new: string[])
M.attach = function(on_reload)
  local seen = {}

  local group = vim.api.nvim_create_augroup("pantry.autoreload.report", {})

  vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    callback = function(event)
      local old, new = seen[event.buf], snapshot(event.buf)
      seen[event.buf] = new
      if old and new then
        on_reload(event.buf, old, new)
      end
    end,
  })
  vim.api.nvim_create_autocmd({ "BufWritePost", "BufNewFile" }, {
    group = group,
    callback = function(event)
      seen[event.buf] = snapshot(event.buf)
    end,
  })
  vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
    group = group,
    callback = function(event)
      seen[event.buf] = nil
    end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    seen[buf] = snapshot(buf)
  end
end

M.detach = function()
  pcall(vim.api.nvim_del_augroup_by_name, "pantry.autoreload.report")
end

return M
