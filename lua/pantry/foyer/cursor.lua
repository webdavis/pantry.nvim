local M = {}

M.snap = function(lines, from, to)
  local before, after
  for _, line in ipairs(lines) do
    if line <= to then
      before = line
    end
    if line >= to and not after then
      after = line
    end
  end
  if to < from then
    return before or after
  end
  return after or before
end

return M
