local M = {}

local users, ours

-- Past its limit Neovim counts again on every jump, so a higher 'maxsearchcount' would only slow those searches down.
M.raise = function(total)
  local current = vim.o.maxsearchcount
  if total > current and total <= 9999 then
    if current ~= ours then
      users = current
    end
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
