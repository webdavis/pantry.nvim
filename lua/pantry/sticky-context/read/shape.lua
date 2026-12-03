local declaration = require("pantry.sticky-context.read.declaration")

local M = {}

local OWN_SCOPE_ENDS = { ["function"] = true, class = true }
local BRANCHES = { condition = true, loop = true }

local is_return = function(node, text_of)
  local first = node:child(0)
  if first and not first:named() and first:type() == "return" then
    return true
  end
  return node:type() == "command" and text_of(node):match("^return%f[%W]") ~= nil
end

local function function_in(node, kind_of)
  local row = node:start()
  if kind_of(node) == "function" then
    return node
  end
  for child in node:iter_children() do
    if child:start() == row then
      local found = function_in(child, kind_of)
      if found then
        return found
      end
    end
  end
end

local name_of = function(node, text_of)
  local named = node:field("name")[1]
  if named then
    return text_of(named)
  end
  local line = text_of(declaration.statement_of(node)):match("[^\n]*")
  return line:match("([%w_.:]+)%s*=")
end

local neighbour = function(statement, step, kind_of, text_of)
  local at = statement[step](statement)
  while at do
    local found = function_in(at, kind_of)
    if found then
      return name_of(found, text_of)
    end
    at = at[step](at)
  end
end

local branch_delta = function(node)
  local name = node:type()
  if name:match("^els?e?if") then
    return 1, 0
  end
  local parent = node:parent()
  if parent and node == parent:field("alternative")[1] then
    return node:field("condition")[1] and 1 or 0, 0
  end
  if
    name:match("clause$")
    or name:match("arm$")
    or name:match("entry$")
    or name:match("^else")
    or name:match("case_item$")
    or name:match("_case$")
    or name:match("_default$")
    or name == "when"
  then
    return 0, 0
  end
  return 1, 1
end

M.of = function(node, kind_of, text_of)
  local found = { branches = 0, depth = 0, returns = 0, notes = { todo = 0, fixme = 0 } }
  local function walk(at, depth)
    for child in at:iter_children() do
      if child:type():find("comment") then
        local said = text_of(child)
        found.notes.todo = found.notes.todo + select(2, said:gsub("%f[%w]TODO%f[%W]", ""))
        found.notes.fixme = found.notes.fixme + select(2, said:gsub("%f[%w]FIXME%f[%W]", ""))
      else
        local kind = kind_of(child)
        if not OWN_SCOPE_ENDS[kind] then
          if child:named() and is_return(child, text_of) then
            found.returns = found.returns + 1
          end
          local child_depth = depth
          if BRANCHES[kind] then
            local decisions, nesting = branch_delta(child)
            found.branches = found.branches + decisions
            child_depth = depth + nesting
            found.depth = math.max(found.depth, child_depth)
          end
          walk(child, child_depth)
        end
      end
    end
  end
  walk(node, 0)
  local statement = declaration.statement_of(node)
  found.neighbours = {
    above = neighbour(statement, "prev_named_sibling", kind_of, text_of),
    below = neighbour(statement, "next_named_sibling", kind_of, text_of),
  }
  return found
end

return M
