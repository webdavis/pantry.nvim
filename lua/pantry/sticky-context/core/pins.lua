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

local off_screen = function(chain, top_line, covered_rows)
  local scopes = {}
  for _, scope in ipairs(chain) do
    if scope.line < top_line + #scopes + covered_rows then
      scopes[#scopes + 1] = scope
    end
  end
  return scopes
end

M.choose = function(chain, limits)
  chain = off_screen(chain, limits.top_line or math.huge, limits.covered_rows or 0)
  local rows = math.min(limits.height, limits.room)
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
