local guard = require("pantry.yamlect.guard")
local plain_list = require("pantry.yamlect.rule_list")
local project_text = require("pantry.yamlect.project_text")

local M = {}

M.load = function(text, path, types)
  if #text > project_text.limit then
    return nil, project_text.too_large
  end

  local env = setmetatable({}, { __index = _G })
  local chunk, problem = load(text, "@" .. path, "t", env)
  if not chunk then
    return nil, problem
  end

  local ok, list = guard.run(chunk, types)
  if not ok then
    return nil, list
  end
  return plain_list(list)
end

return M
