return function(text)
  local module = text:match("\nreturn%s+([%a_][%w_]*)%s*$") or "M"
  local rows, note = {}, nil
  for line in (text .. "\n"):gmatch("(.-)\n") do
    local name = line:match("^function%s+" .. module .. "%.([%a_][%w_]*)%s*%(")
      or line:match("^" .. module .. "%.([%a_][%w_]*)%s*=%s*function%f[^%w_]")
    if name then
      rows[#rows + 1] = { name = name, note = note }
    end
    note = line:match("^%-%-%-%s*(.-)%s*$")
  end
  return rows
end
