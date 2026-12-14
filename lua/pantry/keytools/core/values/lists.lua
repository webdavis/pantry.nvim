local M = {}

local GO = { buffers = "<Cmd>buffer %d<CR>", windows = "<Cmd>%dwincmd w<CR>" }

local key_for = function(index, name, taken)
  if index <= 9 then
    return tostring(index)
  end
  for letter in name:lower():gmatch("%a") do
    if not taken[letter] then
      return letter
    end
  end
end

M.rows = function(kind, things)
  local rows, taken = {}, {}
  for index, thing in ipairs(things) do
    local key = key_for(index, thing.name, taken)
    if key then
      taken[key] = true
      rows[#rows + 1] = {
        key = key,
        kind = "mapping",
        desc = thing.name .. (thing.modified and " [+]" or ""),
        feed = { GO[kind]:format(thing.number) },
      }
    end
  end
  return #rows > 0 and rows or nil
end

return M
