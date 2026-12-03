local time = require("pantry.foyer.time")

local M = {}

M.new = function(root, tools)
  local paths = {}
  local real = function(path)
    if not paths[path] then
      paths[path] = tools.realpath(vim.fs.normalize(path))
    end
    return paths[path]
  end
  local project = { root = real(root), path = tools.display_path(root) }
  local folder = project.root:gsub("/$", "") .. "/"

  project.recent = function(paths)
    local recent = {}
    for _, path in ipairs(paths) do
      if tools.exists(path) then
        local canonical = real(path)
        if vim.startswith(canonical, folder) then
          table.insert(recent, canonical)
        end
      end
    end
    return recent
  end

  project.changed = function(files)
    for _, file in ipairs(files) do
      file.canonical = real(file.path)
    end
    return files
  end

  project.pins = function(config)
    local present = {}
    for _, name in pairs(config or {}) do
      if name and tools.exists(root .. "/" .. name) then
        present[name] = true
      end
    end
    return present
  end

  local mtimes = {}
  project.date = function(built, now)
    for _, section in ipairs({ built.changed, built.recent }) do
      for _, row in ipairs(section) do
        if mtimes[row.path] == nil then
          mtimes[row.path] = tools.mtime(row.path) or false
        end
        row.age = time.age(mtimes[row.path], now)
      end
    end
  end

  return project
end

return M
