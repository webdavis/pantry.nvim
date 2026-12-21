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

local loaded_with_deps = function(ports, name)
  local modules, taken, extras = ports.modules(), { [name] = true }, {}
  local loaded = ports.load(name, extras)
  while loaded.code ~= 0 and #extras < 5 do
    local provider = M.provider(loaded.stderr, modules, taken)
    if not provider then
      break
    end
    taken[provider], extras[#extras + 1] = true, provider
    loaded = ports.load(name, extras)
  end
  return loaded
end

M.new = function(ports)
  return function(names)
    local rows = {}
    for _, name in ipairs(names) do
      rows[#rows + 1] = M.row(name, loaded_with_deps(ports, name))
    end
    return rows
  end
end

return M
