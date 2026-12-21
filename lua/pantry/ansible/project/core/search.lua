local M = {}

local ROLE_PARTS =
  { tasks = true, handlers = true, defaults = true, vars = true, meta = true, templates = true, files = true }

local NEEDLE_DIRS = { template = "templates", copy = "files", file = "files", vars = "vars" }

local join = vim.fs.joinpath

local absolute = function(path)
  return path:sub(1, 1) == "/"
end

M.role_of = function(project, path)
  for _, base in ipairs(project.roles_path) do
    local name, part = path:sub(#base + 2):match("^([^/]+)/([^/]+)/")
    if vim.startswith(path, base .. "/") and ROLE_PARTS[part] then
      return { dir = join(base, name), name = name, part = part }
    end
  end
  local dir, name, part = path:match("^(.*/roles/([^/]+))/([^/]+)/")
  if dir and ROLE_PARTS[part] then
    return { dir = dir, name = name, part = part }
  end
end

M.playbook_dir = function(project, from)
  if from.playbook then
    return vim.fs.dirname(from.path)
  end
  return project.root
end

local first = function(project, candidates)
  for _, candidate in ipairs(candidates) do
    if project.exists(candidate) then
      return candidate
    end
  end
end

local unique = function(list)
  local seen, kept = {}, {}
  for _, path in ipairs(list) do
    path = vim.fs.normalize(path)
    if not seen[path] then
      seen[path] = true
      kept[#kept + 1] = path
    end
  end
  return kept
end

local needle_candidates = function(project, from, source, dirname)
  local role = M.role_of(project, from.path)
  local stack = role and { role.dir, vim.fs.dirname(from.path) } or { vim.fs.dirname(from.path) }
  local candidates = {}
  local named = source:match("^[^/]+") == dirname
  for _, path in ipairs(stack) do
    if not named then
      candidates[#candidates + 1] = join(path, dirname, source)
    end
    candidates[#candidates + 1] = join(path, source)
  end
  local base = M.playbook_dir(project, from)
  if not named then
    candidates[#candidates + 1] = join(base, dirname, source)
  end
  candidates[#candidates + 1] = join(base, source)
  return candidates
end

local task_candidates = function(project, from, source)
  local role = M.role_of(project, from.path)
  local here = vim.fs.dirname(from.path)
  if role then
    local part = role.part == "handlers" and "handlers" or "tasks"
    return { join(role.dir, part, source), join(role.dir, "tasks", source), join(role.dir, source), join(here, source) }
  end
  return { join(here, source), join(M.playbook_dir(project, from), source) }
end

M.file = function(project, from, source, kind)
  local candidates
  if absolute(source) then
    candidates = { source }
  elseif kind == "tasks" then
    candidates = task_candidates(project, from, source)
  elseif kind == "playbook" then
    candidates = { join(vim.fs.dirname(from.path), source) }
  elseif kind == "vars_files" then
    candidates = { join(M.playbook_dir(project, from), source) }
  else
    candidates = needle_candidates(project, from, source, NEEDLE_DIRS[kind])
  end
  candidates = unique(candidates)
  return { candidates = candidates, found = first(project, candidates) }
end

local collection_role = function(project, from, name)
  local namespace, collection, role = name:match("^([%w_]+)%.([%w_]+)%.([%w_]+)$")
  if not namespace then
    return
  end
  local bases = { join(M.playbook_dir(project, from), "collections") }
  vim.list_extend(bases, project.collections_path)
  return vim.tbl_map(function(base)
    return join(base, "ansible_collections", namespace, collection, "roles", role)
  end, bases)
end

M.role = function(project, from, name)
  local candidates = collection_role(project, from, name)
  if absolute(name) then
    candidates = { name }
  elseif not candidates then
    local base = M.playbook_dir(project, from)
    candidates = { join(base, "roles", name) }
    for _, path in ipairs(project.roles_path) do
      candidates[#candidates + 1] = join(path, name)
    end
    local role = M.role_of(project, from.path)
    if role then
      candidates[#candidates + 1] = join(vim.fs.dirname(role.dir), name)
    end
    candidates[#candidates + 1] = join(base, name)
  end
  candidates = unique(candidates)
  return { candidates = candidates, found = first(project, candidates) }
end

M.role_entry = function(project, dir, part)
  for _, name in ipairs({ "main.yml", "main.yaml", "main" }) do
    local path = join(dir, part, name)
    if project.exists(path) then
      return path
    end
  end
end

M.tasks_file = function(project, dir, tasks_from)
  if not tasks_from then
    return M.role_entry(project, dir, "tasks")
  end
  for _, name in ipairs({ tasks_from, tasks_from .. ".yml", tasks_from .. ".yaml" }) do
    local path = join(dir, "tasks", name)
    if project.exists(path) then
      return path
    end
  end
end

M.role_names = function(project)
  local names, seen = {}, {}
  for _, path in ipairs(project.dirs or {}) do
    local name = path:match("/roles/([^/]+)$")
    for _, base in ipairs(project.roles_path) do
      name = name or (vim.fs.dirname(path) == base and vim.fs.basename(path) or nil)
    end
    if name and not seen[name] then
      seen[name] = true
      names[#names + 1] = name
    end
  end
  table.sort(names)
  return names
end

return M
