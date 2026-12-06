local cloudformation = require("pantry.yamlect.builtin.cloudformation")
local kubernetes = require("pantry.yamlect.builtin.kubernetes")
local openapi_version = require("pantry.yamlect.builtin.openapi_version")
local playbook = require("pantry.yamlect.builtin.playbook")

return function(lines)
  if lines[1] and vim.startswith(lines[1], "$ANSIBLE_VAULT;") then
    return "ansible.vars"
  end
  local cloud = cloudformation(lines)
  if cloud then
    return cloud
  end
  local version = openapi_version(lines)
  if version then
    return "openapi", version
  end
  return kubernetes(lines) or playbook(lines)
end
