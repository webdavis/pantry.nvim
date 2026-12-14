local M = {}

M.read = function(path)
  local file = io.open(path, "r")
  if not file then
    return {}
  end
  local text = file:read("*a")
  file:close()
  return vim.json.decode(text)
end

return M
