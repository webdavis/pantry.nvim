local M = { name = ".yamlect.lua" }

M.canonical = function(fs, realpath, path)
  local resolved, problem, code = realpath(path)
  if not resolved then
    return nil, problem, code
  end
  return fs.normalize(resolved, { expand_env = false })
end

M.is_under = function(path, folder)
  return path == folder or vim.startswith(path, folder:gsub("/+$", "") .. "/")
end

M.new = function(deps)
  local fs, realpath = deps.fs, deps.realpath
  return function(path, root)
    if not root then
      return
    end
    path = fs.normalize(path, { expand_env = false })
    for dir in fs.parents(path) do
      local candidate = fs.joinpath(dir, M.name)
      local resolved, problem, code = M.canonical(fs, realpath, candidate)
      if resolved or (code ~= "ENOENT" and code ~= "ENOTDIR") then
        return {
          root = dir,
          path = resolved or candidate,
          relative = path:sub(#dir + (dir:sub(-1) == "/" and 1 or 2)),
          problem = problem,
        }
      end
      if dir == root then
        break
      end
    end
  end
end

return M
