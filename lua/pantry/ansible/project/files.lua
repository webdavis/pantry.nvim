local config = require("pantry.ansible.project.core.config")

local M = {}

local SKIP =
  { [".git"] = true, [".venv"] = true, venv = true, node_modules = true, __pycache__ = true, [".tox"] = true }
local MAX_FILES = 3000

local is_yaml = function(path)
  return path:match("%.ya?ml$") ~= nil
    or path:match("/group_vars/[^.]+$") ~= nil
    or path:match("/host_vars/[^.]+$") ~= nil
end

local read_lines = function(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  return ok and lines or {}
end

M.new = function(yaml)
  local reader = {}
  local cache = {}

  local stamp = function(path)
    local stat = vim.uv.fs_stat(path)
    return stat and ("%d.%d.%d"):format(stat.mtime.sec, stat.mtime.nsec, stat.size)
  end

  local buffer = function(path)
    local buf = vim.fn.bufnr(path)
    if buf > 0 and vim.api.nvim_buf_is_loaded(buf) and not vim.b[buf].pantry_ansible_vault then
      return buf
    end
  end

  -- Parses the file again only when its text changed, since Neovim can move a buffer's changedtick without a change.
  local parse = function(path)
    local buf = buffer(path)
    local source = buf and "b" .. vim.api.nvim_buf_get_changedtick(buf) or stamp(path)
    local cached = cache[path]
    if cached and cached.source == source then
      return cached
    end
    local lines = buf and vim.api.nvim_buf_get_lines(buf, 0, -1, false) or read_lines(path)
    if cached and vim.deep_equal(cached.lines, lines) then
      cached.source = source
      return cached
    end
    local entry = { key = source, source = source, lines = lines }
    if (lines[1] or ""):match("^%$ANSIBLE_VAULT") then
      entry.encrypted = true
    elseif is_yaml(path) then
      local parsed, tree = pcall(yaml.read, table.concat(lines, "\n"))
      entry.tree = parsed and tree or nil
    end
    cache[path] = entry
    return entry
  end

  local walk = function(base, found)
    if vim.fn.isdirectory(base) == 0 then
      return
    end
    for name, kind in
      vim.fs.dir(base, {
        depth = 10,
        skip = function(dir)
          return not SKIP[dir]
        end,
      })
    do
      local path = vim.fs.joinpath(base, name)
      if kind == "directory" then
        found.dirs[#found.dirs + 1] = path
      elseif
        #found.files + #found.templates < MAX_FILES
        and not found.seen[path]
        and not vim.fs.basename(path):match("^%.pantry%-")
      then
        found.seen[path] = true
        if path:match("%.j2$") then
          found.templates[#found.templates + 1] = path
        elseif is_yaml(path) then
          found.files[#found.files + 1] = path
        end
      end
    end
  end

  local inventory = function(paths)
    local sources = {}
    local add = function(path, dir)
      local entry = parse(path)
      sources[#sources + 1] = {
        path = path,
        key = entry.key,
        dir = dir,
        lines = entry.lines,
        tree = path:match("%.ya?ml$") and entry.tree or nil,
        executable = vim.fn.executable(path) == 1,
      }
    end
    for _, path in ipairs(paths) do
      if vim.fn.isdirectory(path) == 1 then
        for name, kind in vim.fs.dir(path) do
          if kind == "file" and not name:match("^%.") and not name:match("%.retry$") then
            add(vim.fs.joinpath(path, name), path)
          end
        end
      elseif vim.uv.fs_stat(path) then
        add(path)
      end
    end
    return sources
  end

  local list = function(root)
    local cfg = vim.fs.joinpath(root, "ansible.cfg")
    local settings = config.read(read_lines(cfg), root, vim.env.HOME or "", {
      ANSIBLE_ROLES_PATH = vim.env.ANSIBLE_ROLES_PATH,
      ANSIBLE_COLLECTIONS_PATH = vim.env.ANSIBLE_COLLECTIONS_PATH,
      ANSIBLE_INVENTORY = vim.env.ANSIBLE_INVENTORY,
    })
    local found = { files = {}, templates = {}, dirs = {}, seen = {} }
    walk(root, found)
    for _, path in ipairs(settings.roles_path) do
      if not vim.startswith(path, root .. "/") then
        walk(path, found)
      end
    end
    table.sort(found.files)
    table.sort(found.templates)
    return settings, found
  end

  reader.paths = function(root)
    local _, found = list(root)
    return vim.list_extend(vim.list_extend({}, found.files), found.templates)
  end

  reader.load = function(path)
    parse(path)
  end

  reader.describe = function(root)
    local settings, found = list(root)
    local exists = {}
    local project = {
      root = root,
      roles_path = settings.roles_path,
      collections_path = settings.collections_path,
      dirs = found.dirs,
      files = {},
      templates = {},
      inventory = inventory(settings.inventory),
      exists = function(path)
        if exists[path] == nil then
          exists[path] = vim.uv.fs_stat(path) ~= nil
        end
        return exists[path]
      end,
    }
    for _, path in ipairs(found.files) do
      local entry = parse(path)
      project.files[#project.files + 1] =
        { path = path, key = entry.key, tree = entry.tree, encrypted = entry.encrypted }
    end
    for _, path in ipairs(found.templates) do
      local entry = parse(path)
      project.templates[#project.templates + 1] = { path = path, key = entry.key, lines = entry.lines }
    end
    return project
  end

  reader.lines = function(path)
    return parse(path).lines
  end

  reader.encrypted = function(path)
    return parse(path).encrypted == true
  end

  reader.forget = function()
    cache = {}
  end

  return reader
end

return M
