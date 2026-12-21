local M = {}

M.row = function(name, loaded)
  if loaded.code == 0 then
    return { plugin = name }
  end
  return { plugin = name, message = loaded.stderr:match("[^\n]*%S[^\n]*") or "failed to load", undo = true }
end

M.provider = function(stderr, modules, taken)
  local missing = stderr:match("module '([^']+)' not found")
  local top = missing and missing:match("^[^.]+")
  for plugin, tops in vim.spairs(modules) do
    if top and not taken[plugin] and vim.tbl_contains(tops, top) then
      return plugin
    end
  end
end

M.new = function(ports)
  return function(names)
    local rows = {}
    for _, name in ipairs(names) do
      rows[#rows + 1] = M.row(name, ports.load(name))
    end
    return rows
  end
end

return M
