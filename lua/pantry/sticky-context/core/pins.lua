local M = {}

local outermost = function(chain, is_anchor)
  for index, scope in ipairs(chain) do
    if is_anchor(scope) then
      return index
    end
  end
end

local is_function = function(scope)
  return scope.kind == "function"
end

local is_key = function(scope)
  return scope.kind == "key" or scope.kind == "section"
end

local nearest = function(chain, first)
  local scopes = {}
  for index = math.max(first, 1), #chain do
    scopes[#scopes + 1] = chain[index]
  end
  return scopes
end

local off_screen = function(chain, top_line)
  local scopes = {}
  for _, scope in ipairs(chain) do
    if scope.line < top_line + #scopes then
      scopes[#scopes + 1] = scope
    end
  end
  return scopes
end

M.choose = function(chain, limits)
  chain = off_screen(chain, limits.top_line or math.huge)
  local rows = math.min(limits.height, limits.room)
  local first = #chain - rows + 1
  local anchor = outermost(chain, is_function) or outermost(chain, is_key)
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
