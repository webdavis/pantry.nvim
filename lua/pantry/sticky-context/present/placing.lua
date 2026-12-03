local M = {}

local GAP = 2

M.place = function(words, room)
  local placed = { beside = {}, below = {} }
  local row, used = "beside", 0
  for _, word in ipairs(words) do
    if row == "beside" and used + GAP + #word > room.beside then
      row, used = "below", 0
    end
    if used + GAP + #word > room[row] then
      break
    end
    placed[row][#placed[row] + 1] = word
    used = used + GAP + #word
  end
  return placed
end

return M
