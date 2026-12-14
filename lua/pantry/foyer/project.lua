local M = {}

M.new = function(root, tools)
  local paths = {}
  local real = function(path)
    if not paths[path] then
      paths[path] = tools.realpath(vim.fs.normalize(path))
    end
    return paths[path]
  end
  local project = { root = real(root) }
  local folder = project.root:gsub("/$", "") .. "/"

  project.recent = function(recent)
    local inside = {}
    for _, path in ipairs(recent) do
      if tools.exists(path) then
        local canonical = real(path)
        if vim.startswith(canonical, folder) then
          table.insert(inside, canonical)
        end
      end
    end
    return inside
  end

  project.pins = function(config)
    local present = {}
    for _, name in pairs(config or {}) do
      if name and tools.exists(project.root .. "/" .. name) then
        present[name] = true
      end
    end
    return present
  end

  return project
end

return M
