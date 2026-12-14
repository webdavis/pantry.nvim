local config = require("pantry.keytools.config")

local M = {}

local enabled = false

M.setup = function(opts)
  config.resolve(opts)
  enabled = true
end

M.disable = function()
  enabled = false
end

M.is_enabled = function()
  return enabled
end

return M
