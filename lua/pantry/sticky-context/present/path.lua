local M = {}

local is_data = function(chain)
  for _, scope in ipairs(chain) do
    if scope.kind == "key" or scope.index then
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

M.jq = function(chain)
  local parts = {}
  for _, scope in ipairs(chain) do
    if scope.index then
      parts[#parts + 1] = ("%s[%d]"):format(#parts == 0 and "." or "", scope.index)
    elseif scope.kind == "key" and scope.name then
      parts[#parts + 1] = jq_key(scope.name)
    end
  end
  return table.concat(parts)
end

M.of = function(chain)
  if is_data(chain) then
    return M.jq(chain)
  end
  local labels = {}
  for index, scope in ipairs(chain) do
    labels[index] = scope.name or scope.text:match("%S+")
  end
  return table.concat(labels, " > ")
end

return M
