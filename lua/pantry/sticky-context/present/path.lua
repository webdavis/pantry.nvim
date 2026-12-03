local M = {}

local is_data = function(chain)
  for _, scope in ipairs(chain) do
    if scope.kind == "key" then
      return true
    end
  end
  return false
end

local jq_key = function(key)
  local double_quoted = key:match('^"(.*)"$')
  local single_quoted = key:match("^'(.*)'$")
  local name = double_quoted or (single_quoted and single_quoted:gsub("''", "'")) or key
  if name:match("^[a-zA-Z_][a-zA-Z_0-9]*$") then
    return "." .. name
  end
  if double_quoted then
    return "." .. key
  end
  local escaped = name:gsub('[%z\1-\31\\"]', function(char)
    return ("\\u%04x"):format(char:byte())
  end)
  return '."' .. escaped .. '"'
end

local jq = function(chain)
  local parts = {}
  for _, scope in ipairs(chain) do
    if scope.index then
      parts[#parts + 1] = ("[%d]"):format(scope.index)
    elseif scope.kind == "key" and scope.name then
      parts[#parts + 1] = jq_key(scope.name)
    end
  end
  return table.concat(parts)
end

local label = function(scope)
  if scope.name then
    return (scope.name:gsub("^#+%s*", ""))
  end
  return scope.text:match("%S+")
end

M.of = function(chain)
  if is_data(chain) then
    return jq(chain)
  end
  local labels = {}
  for index, scope in ipairs(chain) do
    labels[index] = label(scope)
  end
  return table.concat(labels, " > ")
end

return M
