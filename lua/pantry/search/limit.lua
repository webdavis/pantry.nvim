local M = {}

local users, ours

-- Past its limit Neovim counts again on every jump, so a higher 'maxsearchcount' would only slow those searches down.
M.raise = function(total)
  if total > vim.o.maxsearchcount and total <= 9999 then
    users = users or vim.o.maxsearchcount
    ours = total
    vim.o.maxsearchcount = total
  end
end

M.restore = function()
  if users and vim.o.maxsearchcount == ours then
    vim.o.maxsearchcount = users
  end
  users, ours = nil, nil
end

return M
