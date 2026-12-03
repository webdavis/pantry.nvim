local M = {}

local reads_by_itself = function(buf)
  local own = vim.bo[buf].autoread
  if own == nil then
    return vim.go.autoread
  end
  return own
end

M.watches = function(buf)
  return vim.fn.exists("#nvim.autoread") == 1 and reads_by_itself(buf)
end

return M
