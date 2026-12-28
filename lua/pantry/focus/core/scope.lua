local M = {}

M.indent = function(line)
  return (line:find("%S") or 1) - 1
end

local covers_line = function(range, row, line, indent)
  local first, first_col, last, last_col = unpack(range)
  return (first < row or first_col <= indent) and (last > row or line:sub(last_col + 1):match("^[%s,;]*$") ~= nil)
end

local add = function(chain, first, last)
  local top = chain[#chain]
  if not top or top.first ~= first or top.last ~= last then
    chain[#chain + 1] = { first = first, last = last }
  end
end

local blank = function(line)
  return not line or line:match("^%s*$") ~= nil
end

M.paragraph = function(line_at, row, buffer_last)
  local first, last = row, row
  if not blank(line_at(row)) then
    while not blank(line_at(first - 1)) do
      first = first - 1
    end
    while not blank(line_at(last + 1)) do
      last = last + 1
    end
  end
  local chain = { { first = first, last = last } }
  add(chain, 0, buffer_last)
  return chain, 1
end

M.tree = function(ancestors, row, line, indent, buffer_last)
  local index = 1
  while index < #ancestors and not covers_line(ancestors[index], row, line, indent) do
    index = index + 1
  end

  local chain = {}
  for i = index, #ancestors do
    local first, _, last, last_col = unpack(ancestors[i])
    add(chain, first, last_col == 0 and last > first and last - 1 or last)
  end

  local start = 1
  while chain[start + 1] and chain[start].first == chain[start].last do
    start = start + 1
  end
  add(chain, 0, buffer_last)
  return chain, start
end

return M
