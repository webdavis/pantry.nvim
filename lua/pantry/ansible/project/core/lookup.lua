local index = require("pantry.ansible.project.core.index")
local search = require("pantry.ansible.project.core.search")
local tree = require("pantry.ansible.project.core.tree")
local words = require("pantry.ansible.project.core.words")

local M = {}

local GOTO = { file = true, role = true, handler = true, variable = true }
local LINE = { file = true, role = true, handler = true }

local contains = function(spot, row, col)
  local after_start = spot.row < row or (spot.row == row and col >= spot.col)
  local end_row = spot.end_row or spot.row
  local before_end = end_row > row or (end_row == row and col < spot.end_col)
  return after_start and before_end
end

local width = function(spot)
  return ((spot.end_row or spot.row) - spot.row) * 10000 + spot.end_col - spot.col
end

local on = function(idx, path, row, col, kinds, line_kinds)
  local under, line = {}, {}
  for _, spot in ipairs(idx.spots[path] or {}) do
    if kinds[spot.what.kind] and contains(spot, row, col) then
      under[#under + 1] = spot
    elseif line_kinds and line_kinds[spot.what.kind] and spot.row == row then
      line[#line + 1] = spot
    end
  end
  table.sort(under, function(a, b)
    return width(a) < width(b)
  end)
  if #under > 0 then
    return { under[1].what }
  end
  return vim.tbl_map(function(spot)
    return spot.what
  end, line)
end

M.at = function(idx, path, row, col, kinds)
  return on(idx, path, row, col, kinds or {
    file = true,
    role = true,
    handler = true,
    handler_def = true,
    variable = true,
    hosts = true,
    module = true,
    keyword = true,
  }, LINE)[1]
end

local names_of = function(handler)
  local names = vim.list_extend({ handler.name }, handler.listen)
  if handler.role and handler.name then
    names[#names + 1] = handler.role .. " : " .. handler.name
  end
  return names
end

M.handlers = function(idx, name)
  return vim.tbl_filter(function(handler)
    return vim.tbl_contains(names_of(handler), name)
  end, idx.handlers)
end

M.definitions = function(idx, name)
  local found = vim.tbl_filter(function(def)
    return def.name == name
  end, idx.defs)
  table.sort(found, function(a, b)
    local ra, rb = index.rank[a.level], index.rank[b.level]
    if ra ~= rb then
      return ra > rb
    end
    return a.path < b.path or (a.path == b.path and a.row < b.row)
  end)
  return found
end

M.role_entry = function(idx, dir, tasks_from)
  return search.tasks_file(idx.project, dir, tasks_from) or search.role_entry(idx.project, dir, "tasks") or dir
end

M.runtime = function(idx, name)
  return words.magic(name) or idx.locals[name] == true
end

local target = function(idx, what)
  if (what.kind == "file" or what.kind == "role") and what.ref.templated then
    return { { missing = what, templated = true } }
  elseif what.kind == "file" then
    return what.ref.found and { { path = what.ref.found, row = 0, col = 0 } } or { { missing = what } }
  elseif what.kind == "role" then
    return what.ref.found and { { path = M.role_entry(idx, what.ref.found, what.ref.tasks_from), row = 0, col = 0 } }
      or { { missing = what } }
  elseif what.kind == "handler" then
    local found = M.handlers(idx, what.name)
    return #found > 0 and found or { { missing = what } }
  end
  local found = M.definitions(idx, what.name)
  return #found > 0 and found or { { missing = what, runtime = M.runtime(idx, what.name) } }
end

M.targets = function(idx, path, row, col)
  local targets = {}
  local whats = on(idx, path, row, col, GOTO, LINE)
  for _, what in ipairs(whats) do
    vim.list_extend(targets, target(idx, what))
  end
  return targets, whats[1]
end

M.role_info = function(idx, dir)
  local info = { dir = dir, tasks = {}, defaults = {} }
  for _, file in ipairs(idx.project.files) do
    if vim.startswith(file.path, dir .. "/tasks/") then
      info.tasks[#info.tasks + 1] = file.path:sub(#dir + 8)
    end
  end
  for _, def in ipairs(idx.defs) do
    if def.level == "role defaults" and vim.startswith(def.path, dir .. "/") then
      info.defaults[#info.defaults + 1] = def.name
    end
  end
  local meta = idx.trees[search.role_entry(idx.project, dir, "meta") or ""]
  info.description = tree.text(tree.get(tree.get(meta, "galaxy_info"), "description"))
  return info
end

M.uses = function(idx, what)
  if what.kind == "role" then
    return vim.tbl_filter(function(ref)
      return ref.name == what.ref.name
    end, idx.roles)
  elseif what.kind == "handler" or what.kind == "handler_def" then
    local names = { [what.name] = true }
    for _, handler in ipairs(M.handlers(idx, what.name)) do
      for _, name in ipairs(names_of(handler)) do
        names[name] = true
      end
    end
    return vim.tbl_filter(function(notify)
      return names[notify.name]
    end, idx.notifies)
  elseif what.kind == "variable" then
    return vim.tbl_filter(function(use)
      return use.name == what.name
    end, idx.uses)
  elseif what.kind == "file" or what.kind == "template" then
    local path = what.path or what.ref.found
    return vim.tbl_filter(function(ref)
      return path ~= nil and ref.found == path
    end, idx.refs)
  end
  return {}
end

M.subject = function(idx, path, row, col)
  local what =
    M.at(idx, path, row, col, { role = true, handler = true, handler_def = true, variable = true, file = true })
  if what then
    return what
  elseif idx.kinds[path] == "template" then
    return { kind = "template", path = path }
  end
end

return M
