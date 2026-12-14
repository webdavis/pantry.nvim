local M = {}

local enabled = false

M.setup = function()
  enabled = true
end

M.disable = function()
  enabled = false
end

M.is_enabled = function()
  return enabled
end

return M
