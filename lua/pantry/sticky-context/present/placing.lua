local M = {}

local GAP = 2

-- Keeps the facts, in order, that fit beside the line in `columns`.
M.place = function(facts, columns)
  local placed, used = {}, 0
  for _, fact in ipairs(facts) do
    if used + GAP + fact.columns > columns then
      break
    end
    placed[#placed + 1] = fact
    used = used + GAP + fact.columns
  end
  return placed
end

return M
