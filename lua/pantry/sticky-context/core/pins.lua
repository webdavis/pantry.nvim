local M = {}

M.choose = function(chain, limits)
  return { pinned = vim.list_slice(chain, #chain - limits.height + 1) }
end

return M
