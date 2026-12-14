local M = {}

local ROLE_TYPES = {
  ["ansible.tasks"] = true,
  ["ansible.handlers"] = true,
  ["ansible.vars"] = true,
  ["ansible.meta"] = true,
}

local is_template = function(path)
  return path:match("%.j2$") ~= nil
end

M.acts_in = function(buffer)
  if buffer.project == true and buffer.vault == true then
    return true
  end
  if buffer.type then
    return vim.startswith(buffer.type, "ansible.")
  end
  return buffer.project == true and is_template(buffer.path)
end

M.of = function(buffer)
  local role, name = buffer.path:match("^(.*/roles/([^/]+))/")
  if role and (ROLE_TYPES[buffer.type] or is_template(buffer.path)) then
    return { kind = "role", path = role, name = name }
  elseif buffer.type == "ansible.playbook" then
    return { kind = "playbook", path = buffer.path, name = vim.fs.basename(buffer.path) }
  elseif not buffer.yamlect then
    return { problem = "no_yamlect" }
  elseif not M.acts_in(buffer) then
    return { problem = "not_ansible" }
  end
  return { problem = "not_runnable" }
end

return M
