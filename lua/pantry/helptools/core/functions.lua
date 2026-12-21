local from_source = function(text)
  local module = text:match("\nreturn%s+([%a_][%w_]*)%s*$") or "M"
  local rows, note, commenting = {}, nil, false
  for line in (text .. "\n"):gmatch("(.-)\n") do
    local name = line:match("^function%s+" .. module .. "%.([%a_][%w_]*)%s*%(")
      or line:match("^" .. module .. "%.([%a_][%w_]*)%s*=%s*function%s*%(")
    local args = name and line:match("%(([^()]*)%)")
    if name and not name:match("^_") then
      rows[#rows + 1] =
        { name = name, args = args and table.concat(vim.split(vim.trim(args), "%s*,%s*"), ", "), note = note }
    end
    local doc = line:match("^%-%-%-%s*(.-)%s*$")
    if not doc then
      note, commenting = nil, false
    elseif not commenting then
      note, commenting = nil, true
    end
    if doc and not note and doc ~= "" and not doc:match("^@") then
      note = doc
    end
  end
  return rows
end

return function(text, live)
  local rows = from_source(text)
  if not live then
    return rows
  end
  local known = {}
  for _, row in ipairs(rows) do
    known[row.name] = row
  end
  local names = vim.tbl_filter(function(name)
    return not name:match("^_")
  end, live)
  table.sort(names)
  return vim.tbl_map(function(name)
    return { name = name, args = known[name] and known[name].args, note = known[name] and known[name].note }
  end, names)
end
