local M = {}

local OWN_SCOPE_ENDS = { ["function"] = true, class = true }
local BRANCHES = { condition = true, loop = true }

local last_line_of = function(node)
  local _, _, last, last_column = node:range()
  return last_column == 0 and last or last + 1
end

local is_clause = function(node)
  local name = node:type()
  return name:find("clause$")
    or name:find("arm$")
    or name:find("entry$")
    or name:find("^else")
    or name:find("case_item$")
end

M.of = function(node, kind_of)
  local found = { lines = last_line_of(node) - node:start(), branches = 0, depth = 0 }
  local function walk(at, depth)
    for child in at:iter_children() do
      local kind = kind_of(child)
      if not OWN_SCOPE_ENDS[kind] then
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
