local M = {}

local lines = function(buf)
  return vim.api.nvim_buf_get_lines(buf, 0, -1, false)
end

---@param on_reload fun(buf: integer, old: string[], new: string[])
M.attach = function(on_reload)
  local seen = {}

  local group = vim.api.nvim_create_augroup("pantry.autoreload.report", {})

  vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    callback = function(event)
      local old, new = seen[event.buf], lines(event.buf)
      seen[event.buf] = new
      if old then
        on_reload(event.buf, old, new)
      end
    end,
  })
  vim.api.nvim_create_autocmd({ "BufWritePost", "BufNewFile" }, {
    group = group,
    callback = function(event)
      seen[event.buf] = lines(event.buf)
    end,
  })
  vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
    group = group,
    callback = function(event)
      seen[event.buf] = nil
    end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.api.nvim_buf_get_name(buf) ~= "" then
      seen[buf] = lines(buf)
    end
  end
end

M.detach = function()
  pcall(vim.api.nvim_del_augroup_by_name, "pantry.autoreload.report")
end

return M
