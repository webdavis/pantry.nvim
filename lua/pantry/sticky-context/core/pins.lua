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

local has_key = function(scope)
  return scope.key ~= nil
end

local nearest = function(chain, first)
  local scopes = {}
  for index = math.max(first, 1), #chain do
    scopes[#scopes + 1] = chain[index]
  end
  return scopes
end

M.choose = function(chain, limits)
  local rows = math.min(limits.height, limits.room)
  local first = #chain - rows + 1
  local anchor = outermost(chain, is_function) or outermost(chain, has_key)
  local pinned = nearest(chain, first)
  if rows > 0 and anchor and anchor < first then
    pinned = nearest(chain, first + 1)
    table.insert(pinned, 1, chain[anchor])
  end
  return { pinned = pinned, hidden = #chain - #pinned }
end

return M
