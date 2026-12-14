local tree = require("pantry.ansible.project.core.tree")

local M = {}

local new = function()
  return { hosts = {}, groups = {}, vars = {}, members = {}, parents = {}, dynamic = false }
end

local add = function(list, name)
  if not vim.tbl_contains(list, name) then
    list[#list + 1] = name
  end
end

local join = function(found, host, group)
  found.members[host] = found.members[host] or {}
  if group ~= "all" and group ~= "ungrouped" then
    add(found.members[host], group)
  end
end

local child = function(found, parent, name)
  found.parents[name] = found.parents[name] or {}
  add(found.parents[name], parent)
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
        local key, value = text:match("^([%w_]+)%s*=%s*(.*)$")
        if key then
          found.vars[#found.vars + 1] =
            { name = key, path = path, row = row - 1, col = 0, level = "inventory group vars", value = value }
        end
      elseif section == "children" then
        add(found.groups, name)
        child(found, group, name)
      else
        add(found.hosts, name)
        join(found, name, group)
        local col = #line - #rest
        for key, value in rest:gmatch("([%w_]+)=(%S*)") do
          local at = line:find(key .. "=", col, true) or col
          found.vars[#found.vars + 1] =
            { name = key, path = path, row = row - 1, col = at - 1, level = "inventory host vars", value = value }
        end
      end
    end
  end
end

local defs = function(found, path, node, level)
  for _, pair in ipairs(tree.pairs(node)) do
    local text = tree.text(pair.value)
    found.vars[#found.vars + 1] = {
      name = pair.key.text,
      path = path,
      row = pair.key.row,
      col = pair.key.col,
      level = level,
      value = text or "",
      vault = pair.value ~= nil and pair.value.tag == "!vault",
    }
  end
end

local yaml_group
yaml_group = function(found, path, name, node)
  add(found.groups, name)
  for _, pair in ipairs(tree.pairs(tree.get(node, "hosts"))) do
    add(found.hosts, pair.key.text)
    join(found, pair.key.text, name)
    defs(found, path, pair.value, "inventory host vars")
  end
  defs(found, path, tree.get(node, "vars"), "inventory group vars")
  for _, pair in ipairs(tree.pairs(tree.get(node, "children"))) do
    child(found, name, pair.key.text)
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
  for _, groups in pairs(found.members) do
    for _, group in ipairs(groups) do
      for _, parent in ipairs(found.parents[group] or {}) do
        if parent ~= "all" then
          add(groups, parent)
        end
      end
    end
  end
  return found
end

local IMPLICIT = { localhost = true, ["127.0.0.1"] = true, ["::1"] = true }

local glob = function(name)
  return "^" .. name:gsub("[%^%$%(%)%%%.%[%]%+%-%?]", "%%%0"):gsub("%*", ".*") .. "$"
end

local hosts_of = function(found, name)
  if name == "all" or name == "*" then
    return found.hosts
  end
  local test
  if name:sub(1, 1) == "~" then
    local regex = vim.regex("\\v" .. name:sub(2))
    test = function(text)
      return regex:match_str(text) ~= nil
    end
  elseif name:find("*", 1, true) then
    test = function(text)
      return text:match(glob(name)) ~= nil
    end
  else
    test = function(text)
      return text == name
    end
  end
  local hits = {}
  for _, host in ipairs(found.hosts) do
    local groups = found.members[host] or {}
    local ungrouped = name == "ungrouped" and #groups == 0
    if ungrouped or test(host) or vim.iter(groups):any(test) then
      hits[#hits + 1] = host
    end
  end
  if #hits == 0 and IMPLICIT[name] then
    hits[1] = name
  end
  return hits
end

-- shortcut: ranges like web[01:03] and IPv6 addresses in a pattern are read as plain names; parse them when a project uses them.
M.match = function(found, pattern)
  local terms = vim.split(pattern, "[,:]", { trimempty = true })
  local first = vim.trim(terms[1] or "")
  if first:match("^[!&]") then
    table.insert(terms, 1, "all")
  end
  local chosen, order = {}, {}
  local keep = function(host)
    if chosen[host] == nil then
      order[#order + 1] = host
    end
    chosen[host] = true
  end
  for _, term in ipairs(terms) do
    term = vim.trim(term)
    if not term:match("^[!&]") then
      vim.iter(hosts_of(found, term)):each(keep)
    end
  end
  for _, term in ipairs(terms) do
    term = vim.trim(term)
    local mark, name = term:match("^([!&])(.*)$")
    if mark then
      local hit = {}
      for _, host in ipairs(hosts_of(found, name)) do
        hit[host] = true
      end
      for host in pairs(chosen) do
        if (mark == "&") ~= (hit[host] == true) then
          chosen[host] = false
        end
      end
    end
  end
  local matched = vim.tbl_filter(function(host)
    return chosen[host]
  end, order)
  table.sort(matched)
  return matched
end

-- Gives the hosts to pick from, with Ansible's implicit localhost when there are none, and the place of the host to
-- start on: the chosen one, unless the play's pattern leaves it out.
M.offer = function(found, pattern, chosen)
  local offered = #found.hosts > 0 and found or vim.tbl_extend("force", found, { hosts = { "localhost" } })
  local wanted = pattern and not pattern:find("{{", 1, true) and M.match(offered, pattern) or {}
  local targeted = {}
  for _, host in ipairs(wanted) do
    targeted[host] = true
  end
  local first
  for at, host in ipairs(offered.hosts) do
    if host == chosen and (#wanted == 0 or targeted[host]) then
      return offered, at
    end
    first = first or (targeted[host] and at)
  end
  return offered, first or 1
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
