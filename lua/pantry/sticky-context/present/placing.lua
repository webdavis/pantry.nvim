local M = {}

M.gap = function(row, index)
  return row == "below" and index == 1 and "" or "  "
end

local columns = function(word)
  return select(2, word:gsub("[^\128-\191]", ""))
end

M.place = function(facts, room)
  local placed = { beside = {}, below = {} }
  local row, used, limit = "beside", 0, room.beside
  local overflow = room.height == 1 and room.free_rows > 0
  for _, fact in ipairs(facts) do
    local width = columns(fact.text)
    local needed = width + #M.gap(row, #placed[row] + 1)
    if row == "beside" and used + needed > limit and overflow then
      row, used, limit = "below", 0, room.below
      needed = width + #M.gap(row, 1)
    end
    if used + needed > limit then
      break
    end
    placed[row][#placed[row] + 1] = fact
    used = used + needed
  end
  return placed
end

return M
