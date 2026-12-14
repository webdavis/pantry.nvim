local M = {}

M.choices = function(suggestions)
  local rows = {}
  for number, word in ipairs(suggestions or {}) do
    rows[number] = { key = tostring(number), kind = "mapping", desc = word, feed = { tostring(number), "z", "=" } }
  end
  return #rows > 0 and rows or nil
end

return M
