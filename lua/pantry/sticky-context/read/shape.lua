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
        if BRANCHES[kind] then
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
  return found
end

return M
