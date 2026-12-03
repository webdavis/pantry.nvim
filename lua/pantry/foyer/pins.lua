local M = {}

M.present = function(pins, root, exists)
  local present = {}
  for key, name in vim.spairs(pins or {}) do
    local path = name and (root .. "/" .. name)
    if path and key:match("^%a$") and key ~= "q" and exists(path) then
      table.insert(present, { key = key, name = name, path = path })
    end
  end
  return present
end

return M
