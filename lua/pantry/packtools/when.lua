local M = {}

M.read = function(value)
  if value == "startup" then
    return "startup"
  end
  return "late"
end

return M
