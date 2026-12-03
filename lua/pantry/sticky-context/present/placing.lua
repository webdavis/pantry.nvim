local M = {}

local GAP = 2

M.place = function(words, room)
  local placed = { beside = {}, below = {} }
  local used = 0
  for _, word in ipairs(words) do
    if used + GAP + #word > room.beside then
      break
    end
    placed.beside[#placed.beside + 1] = word
    used = used + GAP + #word
  end
  return placed
end

return M
