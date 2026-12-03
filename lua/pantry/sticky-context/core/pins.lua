local M = {}

M.choose = function(chain, limits)
  local rows = math.min(limits.height, limits.room)
  local pinned = vim.list_slice(chain, #chain - rows + 1)
  return { pinned = pinned, hidden = #chain - #pinned }
end

return M
