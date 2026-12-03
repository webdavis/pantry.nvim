local M = {}

M.text = function(current, total)
  return ("%d/%d · ↑%d ↓%d"):format(current, total, current - 1, total - current)
end

return M
