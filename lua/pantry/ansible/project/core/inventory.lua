local tree = require("pantry.ansible.project.core.tree")

local M = {}

local new = function()
  return { hosts = {}, groups = {}, vars = {}, dynamic = false }
end

local add = function(list, name)
  if not vim.tbl_contains(list, name) then
    list[#list + 1] = name
  end
end

local ini = function(found, path, lines)
  local group, section = "ungrouped", "hosts"
  for row, line in ipairs(lines) do
    local text = vim.trim((line:gsub("%s[;#].*$", "")))
    local header = text:match("^%[(.-)%]$")
    if header then
      group, section = header:match("^([^:]+):?(.*)$")
      section = section == "" and "hosts" or section
      add(found.groups, group)
    elseif text ~= "" and not text:match("^[;#]") then
      local name, rest = text:match("^(%S+)%s*(.*)$")
      if section == "vars" then
        local key = text:match("^([%w_]+)%s*=")
        if key then
          found.vars[#found.vars + 1] =
            { name = key, path = path, row = row - 1, col = 0, level = "inventory group vars" }
        end
      elseif section == "children" then
        add(found.groups, name)
      else
        add(found.hosts, name)
        local col = #line - #rest
        for key in rest:gmatch("([%w_]+)=") do
          local at = line:find(key .. "=", col, true) or col
          found.vars[#found.vars + 1] =
            { name = key, path = path, row = row - 1, col = at - 1, level = "inventory host vars" }
        end
      end
    end
  end
end

local defs = function(found, path, node, level)
  for _, pair in ipairs(tree.pairs(node)) do
    found.vars[#found.vars + 1] =
      { name = pair.key.text, path = path, row = pair.key.row, col = pair.key.col, level = level }
  end
end

local yaml_group
yaml_group = function(found, path, name, node)
  add(found.groups, name)
  for _, pair in ipairs(tree.pairs(tree.get(node, "hosts"))) do
    add(found.hosts, pair.key.text)
    defs(found, path, pair.value, "inventory host vars")
  end
  defs(found, path, tree.get(node, "vars"), "inventory group vars")
  for _, pair in ipairs(tree.pairs(tree.get(node, "children"))) do
    yaml_group(found, path, pair.key.text, pair.value)
  end
end

M.read = function(sources)
  local found = new()
  for _, source in ipairs(sources) do
    if source.executable or (source.tree and tree.get(source.tree, "plugin")) then
      found.dynamic = true
    elseif source.tree and source.tree.kind == "map" then
      for _, pair in ipairs(source.tree.pairs) do
        yaml_group(found, source.path, pair.key.text, pair.value)
      end
    elseif source.lines then
      ini(found, source.path, source.lines)
    end
  end
  return found
end

M.graph = function(lines)
  local found = { hosts = {}, groups = {}, members = {} }
  local stack = {}
  for _, line in ipairs(lines) do
    local indent, group = line:match("^([%s|]*)%-?%-?@([^:]+):$")
    local depth = indent and #indent or nil
    if group then
      add(found.groups, group)
      while #stack > 0 and stack[#stack].depth >= depth do
        table.remove(stack)
      end
      stack[#stack + 1] = { depth = depth, group = group }
    else
      local prefix, host = line:match("^([%s|]*)%-%-([^@%s][^%s]*)$")
      if host then
        add(found.hosts, host)
        found.members[host] = found.members[host] or {}
        for _, open in ipairs(stack) do
          if open.depth < #prefix and open.group ~= "all" and open.group ~= "ungrouped" then
            add(found.members[host], open.group)
          end
        end
      end
    end
  end
  table.sort(found.hosts)
  return found
end

return M
