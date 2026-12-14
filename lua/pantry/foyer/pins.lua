local M = {}

M.is_letter = function(key)
  return type(key) == "string" and key:match("^%a$") ~= nil and not key:match("^[jkq]$")
end

M.present = function(pins, root, existing)
  local present = {}
  for key, name in vim.spairs(pins or {}) do
    local path = name and (root .. "/" .. name)
    if path and M.is_letter(key) and existing[name] then
      table.insert(present, { key = key, name = name, path = path })
    end
  end
  return present
end

return M
