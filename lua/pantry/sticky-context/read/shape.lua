local M = {}

local OWN_SCOPE_ENDS = { ["function"] = true, class = true }
local BRANCHES = { condition = true, loop = true }

local last_line_of = function(node)
  local _, _, last, last_column = node:range()
  return last_column == 0 and last or last + 1
end

local is_return = function(node, source)
  local first = node:child(0)
  if first and not first:named() and first:type() == "return" then
    return true
  end
  return node:type() == "command" and vim.treesitter.get_node_text(node, source):match("^return%f[%W]") ~= nil
end

local statement_of = function(node)
  local parent = node:parent()
  while parent and parent:parent() and parent:start() == node:start() and parent:end_() == node:end_() do
    node, parent = parent, parent:parent()
  end
  return node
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

local name_of = function(node, source)
  local named = node:field("name")[1]
  if named then
    return vim.treesitter.get_node_text(named, source)
  end
  local line = vim.treesitter.get_node_text(statement_of(node), source):match("[^\n]*")
  return line:match("([%w_.:]+)%s*=")
end

local neighbour = function(statement, step, kind_of, source)
  local at = statement[step](statement)
  while at do
    local found = function_in(at, kind_of)
    if found then
      return name_of(found, source)
    end
    at = at[step](at)
  end
end

local is_clause = function(node)
  local name = node:type()
  return name:find("clause$")
    or name:find("arm$")
    or name:find("entry$")
    or name:find("^else")
    or name:find("case_item$")
end

M.of = function(node, kind_of, source)
  local found =
    { lines = last_line_of(node) - node:start(), branches = 0, depth = 0, returns = 0, notes = { todo = 0, fixme = 0 } }
  local function walk(at, depth)
    for child in at:iter_children() do
      if child:type():find("comment") then
        local said = vim.treesitter.get_node_text(child, source)
        found.notes.todo = found.notes.todo + select(2, said:gsub("%f[%w]TODO%f[%W]", ""))
        found.notes.fixme = found.notes.fixme + select(2, said:gsub("%f[%w]FIXME%f[%W]", ""))
      elseif not OWN_SCOPE_ENDS[kind_of(child)] then
        local kind = kind_of(child)
        if child:named() and is_return(child, source) then
          found.returns = found.returns + 1
        end
        local child_depth = depth
        if BRANCHES[kind] and child:type() ~= "else_clause" and child:type() ~= "else_statement" then
          found.branches = found.branches + 1
          if not is_clause(child) then
            child_depth = depth + 1
            found.depth = math.max(found.depth, child_depth)
          end
        end
        walk(child, child_depth)
      end
    end
  end
  walk(node, 0)
  local statement = statement_of(node)
  found.neighbours = {
    above = neighbour(statement, "prev_named_sibling", kind_of, source),
    below = neighbour(statement, "next_named_sibling", kind_of, source),
  }
  return found
end

return M
