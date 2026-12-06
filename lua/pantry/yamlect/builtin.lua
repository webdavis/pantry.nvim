local detect_path = require("pantry.yamlect.builtin.paths")
local yaml_path = vim.glob.to_lpeg("**/*.{yml,yaml}")

local M = {}

M.detect = function(file)
  if yaml_path:match(file.path) then
    return detect_path(file)
  end
end

return M
