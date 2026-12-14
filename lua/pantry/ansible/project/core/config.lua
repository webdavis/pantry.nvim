local M = {}

local DEFAULTS = {
  roles_path = "~/.ansible/roles:/usr/share/ansible/roles:/etc/ansible/roles",
  collections_path = "~/.ansible/collections:/usr/share/ansible/collections",
  inventory = "/etc/ansible/hosts",
}

local KEYS = {
  roles_path = "roles_path",
  collections_path = "collections_path",
  collections_paths = "collections_path",
  inventory = "inventory",
  hostfile = "inventory",
}

local ENV = {
  roles_path = "ANSIBLE_ROLES_PATH",
  collections_path = "ANSIBLE_COLLECTIONS_PATH",
  inventory = "ANSIBLE_INVENTORY",
}

local paths = function(text, separator, root, home)
  local found = {}
  for _, path in ipairs(vim.split(text, separator, { trimempty = true })) do
    path = vim.trim(path)
    if path:sub(1, 1) == "~" then
      path = home .. path:sub(2)
    elseif path:sub(1, 1) ~= "/" then
      path = vim.fs.joinpath(root, path)
    end
    found[#found + 1] = vim.fs.normalize(path)
  end
  return found
end

M.read = function(lines, root, home, env)
  local set, section = {}, nil
  for _, line in ipairs(lines) do
    section = line:match("^%s*%[(.-)%]") or section
    local key, value = line:match("^%s*([%w_]+)%s*[=:]%s*(.-)%s*$")
    if section == "defaults" and KEYS[key] then
      set[KEYS[key]] = value
    end
  end
  local found = {}
  for name, default in pairs(DEFAULTS) do
    local separator = name == "inventory" and "," or ":"
    found[name] = paths(env[ENV[name]] or set[name] or default, separator, root, home)
  end
  return found
end

return M
