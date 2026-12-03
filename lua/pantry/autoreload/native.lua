local M = {}

M.autoread = function(buf)
  local own = vim.bo[buf].autoread
  if own == nil then
    return vim.go.autoread
  end
  return own
end

M.watches = function(buf)
  return vim.fn.exists("#nvim.autoread") == 1 and M.autoread(buf)
end

return M
