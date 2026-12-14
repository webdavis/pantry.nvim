local M = {}

local HIDDEN = { all = true, ungrouped = true }

M.hosts = function(lines)
  local hosts, seen, groups = {}, {}, {}
  for _, line in ipairs(lines) do
    local prefix, name = line:match("^([%s|]*)%-%-(.+)$")
    local depth = prefix and #prefix or 0
    name = vim.trim(name or line)
    while #groups > 0 and groups[#groups].depth >= depth do
      groups[#groups] = nil
    end
    if vim.startswith(name, "@") then
      groups[#groups + 1] = { depth = depth, name = name:sub(2):gsub(":$", "") }
    elseif name ~= "" then
      local group = groups[#groups] and groups[#groups].name
      if not seen[name] then
        seen[name] = { name = name, groups = {} }
        hosts[#hosts + 1] = seen[name]
      end
      if group and not HIDDEN[group] and not vim.tbl_contains(seen[name].groups, group) then
        table.insert(seen[name].groups, group)
      end
    end
  end
  return hosts
end

M.matches = function(host, filter)
  if filter == "" then
    return true
  end
  local wanted = filter:lower()
  return host.name:lower():find(wanted, 1, true) ~= nil
    or vim.iter(host.groups):any(function(group)
      return group:lower():find(wanted, 1, true) ~= nil
    end)
end

return M
