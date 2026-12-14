local search = require("pantry.ansible.project.core.search")
local tree = require("pantry.ansible.project.core.tree")

local M = {}

local KINDS = { notify = "handler", roles = "role", role = "role", dependencies = "role", tags = "tag", hosts = "host" }
local ROLE_INCLUDES = { include_role = true, import_role = true }

local OWNER = "^%s*%-?%s*([%w_.]+):%s*$"

local indent = function(line)
  return #line:match("^%s*")
end

local enclosing = function(lines, row, own)
  for at = row - 1, 0, -1 do
    local line = lines[at + 1]
    local depth = line:find("%S") and indent(line)
    if depth and (depth < own or (depth == own and not line:match("^%s*%-"))) then
      return line:match(OWNER), at
    end
  end
end

local owner = function(lines, row, before)
  local key, value = before:match("^%s*%-?%s*([%w_.]+):%s*(.*)$")
  if key == "name" then
    local parent = enclosing(lines, row, indent(before))
    return parent and ROLE_INCLUDES[tree.short(parent)] and "role" or nil, #before - #value
  elseif key then
    return key, #before - #value
  end
  local item = before:match("^%s*%-%s*()")
  if item then
    return enclosing(lines, row, indent(before)), item - 1
  end
end

local SEPARATORS = { host = { "()[%[,:]", "^[%s\"'!&]*()" } }
local LIST = { "()[%[,]", "^[%s\"']*()" }

local start_of = function(before, from, kind)
  local separator, skip = unpack(SEPARATORS[kind] or LIST)
  local value = before:sub(from + 1)
  local last = 0
  for at in value:gmatch(separator) do
    last = at
  end
  local skipped = value:match(skip, last + 1)
  return from + skipped - 1
end

local add = function(items, seen, names, label, base)
  for _, name in ipairs(names) do
    if not seen[name] and vim.startswith(name, base) then
      seen[name] = true
      items[#items + 1] = { word = name, menu = label }
    end
  end
end

local sorted = function(items)
  table.sort(items, function(a, b)
    return a.word < b.word
  end)
  return items
end

local unique = function(names, label, base)
  local items = {}
  add(items, {}, names, label, base)
  return sorted(items)
end

local candidates = {
  handler = function(idx, base)
    local names = {}
    for _, handler in ipairs(idx.handlers) do
      names[#names + 1] = handler.name
      vim.list_extend(names, handler.listen)
    end
    return unique(names, "handler", base)
  end,
  role = function(idx, base)
    return unique(search.role_names(idx.project), "role", base)
  end,
  tag = function(idx, base)
    return unique(vim.list_extend({ "always", "never" }, vim.tbl_keys(idx.tags)), "tag", base)
  end,
  host = function(idx, base, known)
    local items, seen = {}, {}
    add(items, seen, idx.inventory.hosts, "host", base)
    add(items, seen, known and known.hosts or {}, "host", base)
    add(items, seen, { "all" }, "group", base)
    add(items, seen, idx.inventory.groups, "group", base)
    add(items, seen, known and known.groups or {}, "group", base)
    return sorted(items)
  end,
}

M.at = function(idx, lines, row, col, known)
  local before = lines[row + 1]:sub(1, col)
  local key, from = owner(lines, row, before)
  local kind = key and KINDS[key]
  if not kind then
    return nil
  end
  local start = start_of(before, from, kind)
  return { col = start, items = candidates[kind](idx, before:sub(start + 1), known) }
end

return M
