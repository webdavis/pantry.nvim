local M = {}

local DEFAULT_CALLBACKS = "~/.ansible/plugins/callback:/usr/share/ansible/plugins/callback"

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

M.role_playbook = function(role, hosts, tasks_from)
  if tasks_from then
    return {
      "- name: " .. quoted("Chosen tasks of role " .. role.name),
      "  hosts: " .. quoted(hosts),
      "  gather_facts: false",
      "  tasks:",
      "    - ansible.builtin.import_role:",
      "        name: " .. quoted(role.name),
      "        tasks_from: " .. quoted(tasks_from),
    }
  end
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

local configured = function(lines)
  local section
  for _, line in ipairs(lines) do
    section = line:match("^%s*%[(.-)%]") or section
    local value = section == "defaults" and line:match("^%s*callback_plugins%s*[=:]%s*(.-)%s*$")
    if value then
      return value
    end
  end
end

local from_root = function(root, paths)
  return table.concat(
    vim.tbl_map(function(path)
      return (path:match("^[/~$]") or path == "") and path or vim.fs.joinpath(root, path)
    end, vim.split(paths, ":", { plain = true })),
    ":"
  )
end

M.callback_plugins = function(ours, project)
  local cfg = configured(project.cfg)
  local theirs = project.env or (cfg and from_root(project.root, cfg)) or DEFAULT_CALLBACKS
  return ours .. ":" .. theirs
end

return M
