local lookup = require("pantry.ansible.project.core.lookup")
local words = require("pantry.ansible.project.core.words")

local M = {}

local COLLECTION = "^[%w_]+%.[%w_]+%.[%w_]+$"

local warn = function(found, at, kind, name)
  found[#found + 1] = { row = at.row, col = at.col, end_col = at.end_col, kind = kind, name = name }
end

local undefined = function(idx)
  local known = {}
  for _, def in ipairs(idx.defs) do
    known[def.name] = true
  end
  for _, use in ipairs(idx.uses) do
    known[use.name] = known[use.name] or use.guarded
  end
  return function(name)
    return not (known[name] or idx.locals[name] or words.magic(name) or (idx.encrypted and name:match("^vault_")))
  end
end

local unfound = function(ref, name, may_be_collection)
  local collection = may_be_collection and name:match(COLLECTION) and not name:match("%.ya?ml$")
  return not ref.templated and not ref.found and not collection
end

M.find = function(idx, path)
  local found = {}
  for _, notify in ipairs(idx.notifies) do
    if notify.path == path and not notify.templated and #lookup.handlers(idx, notify.name) == 0 then
      warn(found, notify, "no_handler", notify.name)
    end
  end
  for _, role in ipairs(idx.roles) do
    if role.path == path and unfound(role, role.name, true) then
      warn(found, role, "no_role", role.name)
    end
  end
  for _, ref in ipairs(idx.refs) do
    if ref.path == path and not ref.optional and unfound(ref, ref.source, ref.kind == "playbook") then
      warn(found, ref, ref.kind == "template" and "no_template" or "no_file", ref.source)
    end
  end
  local guessed = vim.iter(idx.notifies):any(function(notify)
    return notify.templated
  end)
  for _, handler in ipairs(guessed and {} or idx.handlers) do
    local name = handler.name or handler.listen[1]
    if handler.path == path and name and #lookup.uses(idx, { kind = "handler_def", name = name }) == 0 then
      warn(found, handler, "unnotified", name)
    end
  end
  local missing = not idx.inventory.dynamic and undefined(idx)
  for _, use in ipairs(missing and idx.uses or {}) do
    if use.path == path and missing(use.name) then
      warn(found, use, "undefined", use.name)
    end
  end
  table.sort(found, function(a, b)
    return a.row < b.row or (a.row == b.row and a.col < b.col)
  end)
  return found
end

return M
