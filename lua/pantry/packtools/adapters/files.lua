local M = {}

local pack_roots = {}

local pack_folders = function()
  local found = {}
  for _, folder in ipairs(vim.fn.globpath(vim.o.packpath, "pack/*/opt/*", false, true)) do
    local name = folder:match("[^/]+$")
    found[name] = found[name] or folder
  end
  return found
end

M.root = function(entry)
  if entry.dir then
    return entry.dir
  end
  local known = pack_roots[vim.o.packpath]
  if not (known and known[entry.name]) then
    known = pack_folders()
    pack_roots[vim.o.packpath] = known
  end
  return known[entry.name]
end

M.exists = function(path)
  return vim.fn.isdirectory(path) == 1
end

M.on_path = function(entries)
  local folders, packed = {}, {}
  for _, path in ipairs(vim.opt.runtimepath:get()) do
    path = vim.fs.normalize(path)
    folders[path] = true
    packed[path:match("/pack/[^/]+/opt/([^/]+)$") or ""] = true
  end
  local early = {}
  for _, entry in ipairs(entries) do
    early[entry.name] = entry.dir and folders[vim.fs.normalize(entry.dir)] or (not entry.dir and packed[entry.name])
  end
  return early
end

local roots = {}

M.holds = function(entry, path)
  local key = entry.dir or entry.name
  roots[key] = roots[key] or M.root(entry)
  return roots[key] ~= nil and vim.uv.fs_stat(roots[key] .. "/" .. path) ~= nil
end

return M
