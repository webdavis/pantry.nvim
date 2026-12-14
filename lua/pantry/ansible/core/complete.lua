local M = {}

M.words = function(names, typed)
  local done = typed:match("^(.*%s)") or ""
  local found, seen = {}, {}
  for _, name in ipairs(names) do
    local word = vim.startswith(name, typed) and name:sub(#done + 1):match("^%S+")
    if word and not seen[word] then
      seen[word] = true
      found[#found + 1] = word
    end
  end
  return found
end

return M
