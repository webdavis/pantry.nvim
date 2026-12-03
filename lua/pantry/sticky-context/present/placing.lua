local M = {}

local GAP = 2

local columns = function(word)
  return select(2, word:gsub("[^\128-\191]", ""))
end

M.place = function(words, room)
  local placed = { beside = {}, below = {} }
  local row, used = "beside", 0
  for _, word in ipairs(words) do
    if row == "beside" and used + GAP + columns(word) > room.beside then
      row, used = "below", 0
    end
    if used + GAP + columns(word) > room[row] then
      break
    end
    placed[row][#placed[row] + 1] = word
    used = used + GAP + columns(word)
  end
  return placed
end

return M
