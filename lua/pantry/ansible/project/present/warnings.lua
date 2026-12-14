local M = {}

local TEXT = {
  no_handler = "No handler named %s",
  no_role = "No role %s where Ansible looks",
  no_file = "No file %s where Ansible looks",
  no_template = "No template %s where Ansible looks",
}

M.message = function(warning)
  return TEXT[warning.kind]:format(warning.name)
end

return M
