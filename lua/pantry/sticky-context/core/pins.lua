local M = {}

local PRIORITY = { ["function"] = 2, key = 1, section = 1 }

M.priority = function(scope)
  return PRIORITY[scope.kind] or 0
end

local outermost_anchor = function(chain)
  local anchor, highest = nil, 0
  for index, scope in ipairs(chain) do
    local priority = M.priority(scope)
    if priority > highest then
      anchor, highest = index, priority
    end
  end
  return anchor
end

local nearest = function(chain, first)
  local scopes = {}
  for index = math.max(first, 1), #chain do
    scopes[#scopes + 1] = chain[index]
  end
  return scopes
end

-- `row` of a scope is the window row of its line, and is negative above the window.
local off_screen = function(chain, covered_rows, most_pinned)
  local scopes = {}
  for _, scope in ipairs(chain) do
    if (scope.row or -1) < math.min(#scopes, most_pinned) + covered_rows then
      scopes[#scopes + 1] = scope
    end
  end
  return scopes
end

M.choose = function(chain, limits)
  local rows = math.min(limits.height, limits.room)
  chain = off_screen(chain, limits.covered_rows or 0, rows)
  local first = #chain - rows + 1
  local anchor = outermost_anchor(chain)
  local pinned = nearest(chain, first)
  if rows > 0 and anchor and anchor < first then
    pinned = nearest(chain, first + 1)
    table.insert(pinned, 1, chain[anchor])
  end
  return { pinned = pinned, hidden = #chain - #pinned }
end

M.opening = function(pinned, lit)
  for index = #pinned, 1, -1 do
    local scope = pinned[index]
    if scope.line <= lit.first and scope.last >= lit.last then
      return scope.line
    end
  end
end

return M
