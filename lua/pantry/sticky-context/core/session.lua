local M = {}

M.breakpoints = function(signs, block)
  local count = 0
  for _, sign in ipairs(signs) do
    if sign.lnum >= block.line and sign.lnum <= block.last then
      count = count + 1
    end
  end
  return count
end

return M
