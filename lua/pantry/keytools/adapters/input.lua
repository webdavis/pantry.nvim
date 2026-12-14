local M = {}

M.read_key = function()
  return vim.fn.keytrans(vim.fn.getcharstr())
end

M.read_key_after = function(_, work)
  work()
  return M.read_key()
end

M.waiting = function()
  return vim.fn.getchar(1) ~= 0
end

return M
