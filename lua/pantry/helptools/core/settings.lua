local flatten
flatten = function(value, path, rows)
  if type(value) == "table" and not vim.islist(value) then
    for key, inner in pairs(value) do
      if not tostring(key):match("^_") then
        flatten(inner, path and path .. "." .. tostring(key) or tostring(key), rows)
      end
    end
  elseif type(value) == "function" then
    rows[#rows + 1] = { path = path, default = "function", type = "function" }
  else
    rows[#rows + 1] = { path = path, default = value, type = vim.islist(value) and "list" or type(value) }
  end
  return rows
end

return function(defaults)
  local rows = flatten(defaults, nil, {})
  table.sort(rows, function(a, b)
    return a.path < b.path
  end)
  return rows
end
