local M = {}

M.choose = function(chain, limits)
  local pinned = vim.list_slice(chain, #chain - limits.height + 1)
  return { pinned = pinned, hidden = #chain - #pinned }
end

return M
