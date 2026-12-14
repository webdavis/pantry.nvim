local M = {}

M.of = function(key_table, mode)
  local found = {}
  for _, entry in ipairs(key_table.follow(mode, {})) do
    if entry.longer then
      found[#found + 1] = entry.key
    end
  end
  return found
end

return M
