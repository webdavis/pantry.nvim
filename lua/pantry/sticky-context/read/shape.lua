local M = {}

local OWN_SCOPE_ENDS = { ["function"] = true, class = true }
local BRANCHES = { condition = true, loop = true }

local last_line_of = function(node)
  local _, _, last, last_column = node:range()
  return last_column == 0 and last or last + 1
end

M.of = function(node, kind_of)
  local found = { lines = last_line_of(node) - node:start(), branches = 0 }
  local function walk(at)
    for child in at:iter_children() do
      local kind = kind_of(child)
      if not OWN_SCOPE_ENDS[kind] then
        if BRANCHES[kind] then
          found.branches = found.branches + 1
        end
        walk(child)
      end
    end
  end
  walk(node)
  return found
end

return M
