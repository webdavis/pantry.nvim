local M = {}

local KINDS = { notify = "handler" }

local OWNER = "^%s*%-?%s*([%w_.]+):%s*$"

local indent = function(line)
  return #line:match("^%s*")
end

local owner = function(lines, row, before)
  local key, value = before:match("^%s*%-?%s*([%w_.]+):%s*(.*)$")
  if key then
    return key, #before - #value
  end
  local item = before:match("^%s*%-%s*()")
  if not item then
    return nil
  end
  local own = indent(before)
  for at = row - 1, 0, -1 do
    local line = lines[at + 1]
    local depth = line:find("%S") and indent(line)
    if depth and (depth < own or (depth == own and not line:match("^%s*%-"))) then
      return line:match(OWNER), item - 1
    end
  end
end

local start_of = function(before, from)
  local value = before:sub(from + 1)
  local last = 0
  for at in value:gmatch("()[%[,]") do
    last = at
  end
  local skipped = value:match("^[%s\"']*()", last + 1)
  return from + skipped - 1
end

local unique = function(names, label, base)
  local items, seen = {}, {}
  for _, name in ipairs(names) do
    if not seen[name] and vim.startswith(name, base) then
      seen[name] = true
      items[#items + 1] = { word = name, menu = label }
    end
  end
  table.sort(items, function(a, b)
    return a.word < b.word
  end)
  return items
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
}

M.at = function(idx, lines, row, col)
  local before = lines[row + 1]:sub(1, col)
  local key, from = owner(lines, row, before)
  local kind = key and KINDS[key]
  if not kind then
    return nil
  end
  local start = start_of(before, from)
  return { col = start, items = candidates[kind](idx, before:sub(start + 1)) }
end

return M
