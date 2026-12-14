local config = require("pantry.packtools.config")

local M = {}

local enabled = false

M.setup = function(_, opts)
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
