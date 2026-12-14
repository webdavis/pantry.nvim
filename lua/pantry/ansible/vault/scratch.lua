local M = {}

-- A buffer for decrypted text that gets no swap file or undo file. Every write command runs on_write instead of
-- writing a file.
M.new = function(on_write)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "acwrite"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].undofile = false
  vim.api.nvim_create_autocmd({ "BufWriteCmd", "FileWriteCmd", "FileAppendCmd" }, { buffer = buf, callback = on_write })
  return buf
end

return M
