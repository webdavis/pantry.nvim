local M = {}

M.candidates = vim.split("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", "")

M.keys = function(key_table, mode, prefix, candidates, buffer)
  local taken = {}
  for _, entry in ipairs(key_table.follow(mode, prefix, buffer)) do
    taken[entry.key] = true
  end
  local unused = {}
  for _, key in ipairs(candidates) do
    if not taken[key] then
      unused[#unused + 1] = key
    end
  end
  return unused
end

return M
