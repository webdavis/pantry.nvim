local cloudformation = require("pantry.yamlect.builtin.cloudformation")
local kubernetes = require("pantry.yamlect.builtin.kubernetes")
local line_value = require("pantry.yamlect.builtin.line_value")
local playbook = require("pantry.yamlect.builtin.playbook")

local has_version = function(lines, row, key, major)
  local value = line_value.top_level(lines, row, key)
  return value and vim.startswith(value, major)
end

local openapi = function(lines)
  for row in ipairs(lines) do
    if has_version(lines, row, "openapi:", "3") or has_version(lines, row, "swagger:", "2") then
      return "openapi"
    end
  end
end

return function(lines)
  if lines[1] and vim.startswith(lines[1], "$ANSIBLE_VAULT;") then
    return "ansible.vars"
  end
  return cloudformation(lines) or openapi(lines) or kubernetes(lines) or playbook(lines)
end
