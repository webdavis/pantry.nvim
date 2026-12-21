local index = require("pantry.ansible.project.core.index")
local yaml = require("pantry.ansible.project.yaml")

local M = {}

M.ROOT = "/lab"

M.needs_yaml = function()
  assert(yaml.available(), "The yaml tree-sitter parser is not built: just t ansible builds it")
end

local lines = function(text)
  return vim.split(text, "\n")
end

M.project = function(files, opts)
  opts = opts or {}
  local project = {
    root = M.ROOT,
    roles_path = opts.roles_path or { "/home/.ansible/roles" },
    collections_path = {},
    dirs = {},
    files = {},
    templates = {},
    inventory = {},
  }
  local exists = {}
  for name, body in pairs(files) do
    local path = name:sub(1, 1) == "/" and name or M.ROOT .. "/" .. name
    exists[path] = true
    local dir = vim.fs.dirname(path)
    while dir ~= "/" and not exists[dir] do
      exists[dir] = true
      project.dirs[#project.dirs + 1] = dir
      dir = vim.fs.dirname(dir)
    end
    if path:match("%.j2$") then
      project.templates[#project.templates + 1] = { path = path, lines = lines(body) }
    elseif path:match("%.ini$") then
      project.inventory[#project.inventory + 1] = { path = path, lines = lines(body) }
    elseif body:match("^%$ANSIBLE_VAULT") then
      project.files[#project.files + 1] = { path = path, encrypted = true }
    elseif path:match("%.ya?ml$") or path:match("_vars/") then
      local file = { path = path, tree = yaml.read(body) }
      project.files[#project.files + 1] = file
      if vim.tbl_contains(opts.inventory or {}, name) then
        project.inventory[#project.inventory + 1] = { path = path, tree = file.tree }
      end
    end
  end
  table.sort(project.files, function(a, b)
    return a.path < b.path
  end)
  project.exists = function(path)
    return exists[path] == true
  end
  return project
end

M.index = function(files, opts)
  return index.build(M.project(files, opts))
end

M.path = function(name)
  return M.ROOT .. "/" .. name
end

M.where = function(list)
  return vim.tbl_map(function(item)
    return ("%s:%d"):format(item.path:sub(#M.ROOT + 2), item.row + 1)
  end, list)
end

M.tools = function(root)
  local found = require("tests.helpers.ansible").needs_ansible()
  for _, tool in ipairs({ "ansible", "ansible-doc", "ansible-inventory", "ansible-playbook" }) do
    local path = root .. "/.venv/bin/" .. tool
    local command = found[1] == "uvx" and ("uvx --offline --from ansible-core " .. tool) or tool
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    vim.fn.writefile({ "#!/bin/sh", "exec " .. command .. ' "$@"' }, path)
    vim.fn.setfperm(path, "rwxr-xr-x")
  end
end

-- A scratch project where each way Ansible could run the project's code leaves a MARK file in the project.
M.trapped = function()
  local root = vim.fn.resolve(vim.fn.tempname())
  local mark = function(what)
    return root .. "/MARK-" .. what
  end
  local py = function(what)
    return ("open(%q, 'w').close()"):format(mark(what))
  end
  local files = {
    ["ansible.cfg"] = { "[defaults]", "inventory = inventory/hosts.sh", "vault_password_file = pw.sh" },
    ["inventory/hosts.sh"] = {
      "#!/bin/sh",
      "touch " .. mark("inventory"),
      [[echo '{"web": {"hosts": ["localhost"], "vars": {"ansible_connection": "local"}}, "_meta": {"hostvars": {}}}']],
    },
    ["pw.sh"] = { "#!/bin/sh", "touch " .. mark("vault-password"), "echo scratch" },
    ["callback_plugins/mark.py"] = {
      py("callback"),
      "from ansible.plugins.callback import CallbackBase",
      "class CallbackModule(CallbackBase):",
      "    CALLBACK_VERSION = 2.0",
      "    CALLBACK_TYPE = 'aggregate'",
      "    CALLBACK_NAME = 'mark'",
      "    CALLBACK_NEEDS_ENABLED = False",
    },
    ["filter_plugins/mark.py"] = {
      py("filter"),
      "class FilterModule:",
      "    def filters(self):",
      "        return {'marked': lambda value: value}",
    },
    ["group_vars/all.yml"] = { ([[danger: "{{ lookup('pipe', 'touch %s') }}"]]):format(mark("lookup")) },
    ["roles/web/defaults/main.yml"] = { "web_port: 8080" },
    ["roles/web/tasks/main.yml"] = {
      "- name: Leave a mark",
      "  command: touch " .. mark("role"),
      "  tags: [pantry_eval]",
    },
    ["tasks/extra.yml"] = { "- debug: msg=extra" },
    ["templates/motd.j2"] = { "Hello {{ greeting }}" },
    ["site.yml"] = {
      "- hosts: web",
      "  vars:",
      [[    greeting: "{{ 'hi' | marked }}"]],
      "  roles:",
      "    - web",
      "  tasks:",
      "    - include_tasks: tasks/extra.yml",
      "    - template:",
      "        src: motd.j2",
      "        dest: /nowhere/motd",
      "      notify: restart",
      [[    - debug: msg="{{ greeting }} {{ danger }} {{ web_port }}"]],
      "      when: greeting is defined",
      "  handlers:",
      "    - name: restart",
      "      debug: msg=r",
    },
  }
  for name, body in pairs(files) do
    local path = root .. "/" .. name
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    vim.fn.writefile(body, path)
  end
  vim.fn.setfperm(root .. "/inventory/hosts.sh", "rwxr-xr-x")
  vim.fn.setfperm(root .. "/pw.sh", "rwxr-xr-x")
  return root
end

M.marks = function(root)
  return vim.tbl_map(vim.fs.basename, vim.fn.glob(root .. "/MARK-*", true, true))
end

-- A project of 231 YAML files: 10 roles of 20 task files of 30 tasks each, as the review of speed used.
M.large = function()
  local root = vim.fn.resolve(vim.fn.tempname())
  local write = function(name, lines)
    vim.fn.mkdir(vim.fs.dirname(root .. "/" .. name), "p")
    vim.fn.writefile(lines, root .. "/" .. name)
  end
  write("ansible.cfg", { "[defaults]", "inventory = inventory.ini" })
  write("inventory.ini", { "[web]", "localhost ansible_connection=local" })
  local site = { "- hosts: web", "  gather_facts: false", "  roles:" }
  for r = 1, 10 do
    site[#site + 1] = "    - role" .. r
    local main = {}
    for f = 1, 20 do
      main[#main + 1] = "- import_tasks: t" .. f .. ".yml"
      local tasks = {}
      for k = 1, 30 do
        vim.list_extend(tasks, {
          ("- name: Task %d %d"):format(f, k),
          "  ansible.builtin.debug:",
          ('    msg: "{{ greeting_%d }} {{ item }}"'):format(r),
          "  loop: [1, 2]",
          ("  when: flag_%d | default(true)"):format(r),
          "  notify: restart " .. r,
        })
      end
      write(("roles/role%d/tasks/t%d.yml"):format(r, f), tasks)
    end
    write(("roles/role%d/tasks/main.yml"):format(r), main)
    write(
      ("roles/role%d/defaults/main.yml"):format(r),
      { ("greeting_%d: hello"):format(r), ("flag_%d: true"):format(r) }
    )
    write(("roles/role%d/handlers/main.yml"):format(r), { "- name: restart " .. r, "  ansible.builtin.debug: msg=r" })
  end
  write("site.yml", site)
  return root
end

return M
