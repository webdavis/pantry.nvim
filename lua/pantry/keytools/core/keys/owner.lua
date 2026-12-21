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

local owner_in = function(list, source)
  if not source then
    return nil
  end
  local found, longest = nil, 0
  for _, entry in ipairs(list) do
    if entry.root and #entry.root >= longest and holds(entry.root, source) then
      found, longest = entry.name, #entry.root
    end
  end
  return found
end

M.name = function(source, roots)
  return owner_in(named(roots), source)
end

local default_of_neovim = function(record)
  return record.source == nil and (record.desc or ""):match("^:help %S+%-default$") ~= nil
end

M.named = function(records, roots)
  local list, by_source = named(roots), {}
  return vim.tbl_map(function(record)
    local default = default_of_neovim(record)
    local bundled = record.source == nil or roots.runtime and holds(roots.runtime, record.source)
    local source = record.source or ""
    if by_source[source] == nil then
      by_source[source] = owner_in(list, record.source) or false
    end
    return vim.tbl_extend("force", record, {
      owner = default and "neovim" or by_source[source] or nil,
      from_neovim = (default or bundled) or nil,
    })
  end, records)
end

return M
