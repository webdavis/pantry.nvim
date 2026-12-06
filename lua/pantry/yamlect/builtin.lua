local detect_content = require("pantry.yamlect.builtin.content")
local detect_path = require("pantry.yamlect.builtin.paths")
local yaml_path = require("pantry.yamlect.builtin.yaml_glob")("**/*")

local M = {}

M.detect = function(file)
  if yaml_path:match(file.path) then
    return detect_path(file) or detect_content(file.lines)
  end
end

return M
