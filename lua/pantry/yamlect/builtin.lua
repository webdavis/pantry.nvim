local detect_content = require("pantry.yamlect.builtin.content")
local detect_path = require("pantry.yamlect.builtin.paths")
local yaml_path = require("pantry.yamlect.builtin.yaml_glob")("**/*")

local M = {}

M.detect = function(file)
  if yaml_path:match(file.path) then
    local name, rule = detect_path(file)
    if name then
      return name, "path: " .. rule
    end
    name = file.lines and detect_content(file.lines)
    if name then
      return name, "content: " .. name
    end
  end
end

return M
