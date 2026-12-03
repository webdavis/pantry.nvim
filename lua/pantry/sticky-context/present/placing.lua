local M = {}

local GAP = 2

local columns = function(word)
  return select(2, word:gsub("[^\128-\191]", ""))
end

M.place = function(facts, room)
  local placed = { beside = {}, below = {} }
  local row, used = "beside", 0
  local below = room.height == 1 and room.free_rows > 0 and room.below or 0
  for _, fact in ipairs(facts) do
    local width = columns(fact.text)
    if row == "beside" and used + GAP + width > room.beside then
      row, used = "below", 0
    end
    if used + GAP + width > (row == "beside" and room.beside or below) then
      break
    end
    placed[row][#placed[row] + 1] = fact
    used = used + GAP + width
  end
  return placed
end

return M
