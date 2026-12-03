local M = {}

local outermost = function(chain, kind)
  for index, scope in ipairs(chain) do
    if scope.kind == kind then
      return index
    end
  end
end

M.choose = function(chain, limits)
  local rows = math.min(limits.height, limits.room)
  local first = #chain - rows + 1
  local anchor = outermost(chain, "function")
  local pinned = vim.list_slice(chain, first)
  if anchor and anchor < first then
    pinned = vim.list_extend({ chain[anchor] }, vim.list_slice(chain, first + 1))
  end
  return { pinned = pinned, hidden = #chain - #pinned }
end

return M
