local M = {}

M.argv = function(program, playbook, mode)
  local argv = vim.list_extend(vim.list_extend({}, program), { playbook })
  if mode == "check" then
    vim.list_extend(argv, { "--check", "--diff" })
  end
  return argv
end

local quoted = function(text)
  return vim.json.encode(text)
end

M.role_playbook = function(role, hosts)
  return {
    "- name: " .. quoted("Role " .. role.name),
    "  hosts: " .. quoted(hosts),
    "  roles:",
    "    - role: " .. quoted(role.name),
  }
end

M.role_playbook_path = function(role, id)
  return vim.fs.joinpath(vim.fs.dirname(vim.fs.dirname(role.path)), (".pantry-role-%d.yml"):format(id))
end

return M
