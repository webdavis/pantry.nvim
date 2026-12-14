local M = {}

M.variable = function(line, col)
  local first, last = col + 1, col + 1
  if not line:sub(first, first):match("[%w_]") then
    return nil
  end
  while first > 1 and line:sub(first - 1, first - 1):match("[%w_]") do
    first = first - 1
  end
  while last < #line and line:sub(last + 1, last + 1):match("[%w_]") do
    last = last + 1
  end
  return line:sub(first, last):match("^vault_[%w_]+$")
end

M.defines = function(lines, name)
  for row, line in ipairs(lines) do
    if line:match("^%s*" .. name .. "%s*:") then
      return row
    end
  end
end

M.order = function(paths, folder)
  local sorted = vim.deepcopy(paths)
  table.sort(sorted, function(a, b)
    local a_here, b_here = vim.fs.dirname(a) == folder, vim.fs.dirname(b) == folder
    if a_here ~= b_here then
      return a_here
    end
    return a < b
  end)
  return sorted
end

return M
