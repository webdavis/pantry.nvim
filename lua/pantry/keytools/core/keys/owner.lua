local M = {}

local named = function(roots)
  local list = {}
  for _, root in ipairs(roots.plugins) do
    list[#list + 1] = { root = root, name = root:match("[^/]+$") }
  end
  list[#list + 1] = { root = roots.config, name = "config" }
  list[#list + 1] = { root = roots.runtime, name = "neovim" }
  return list
end

local holds = function(root, path)
  return path:sub(1, #root + 1) == root .. "/"
end

M.name = function(source, roots)
  if not source then
    return nil
  end
  local found, longest = nil, 0
  for _, entry in ipairs(named(roots)) do
    if entry.root and #entry.root >= longest and holds(entry.root, source) then
      found, longest = entry.name, #entry.root
    end
  end
  return found
end

local default_of_neovim = function(record)
  return record.source == nil and (record.desc or ""):match("^:help %S+%-default$") ~= nil
end

M.named = function(records, roots)
  return vim.tbl_map(function(record)
    local default = default_of_neovim(record)
    local bundled = record.source == nil or roots.runtime and holds(roots.runtime, record.source)
    return vim.tbl_extend("force", record, {
      owner = default and "neovim" or M.name(record.source, roots),
      from_neovim = (default or bundled) or nil,
    })
  end, records)
end

return M
