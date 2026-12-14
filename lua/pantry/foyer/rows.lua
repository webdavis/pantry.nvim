local M = {}

local DIGITS = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }

M.assign = function(assigned, targets)
  local keys, used = {}, {}
  for target, key in pairs(assigned) do
    keys[target], used[key] = key, true
  end
  local next_digit = 1
  for _, target in ipairs(targets) do
    while used[DIGITS[next_digit]] do
      next_digit = next_digit + 1
    end
    if not keys[target] and DIGITS[next_digit] then
      keys[target], used[DIGITS[next_digit]] = DIGITS[next_digit], true
    end
  end
  return keys
end

return M
