local cells = function(row)
  local n = 0
  for _, chunk in ipairs(row) do
    n = n + select(2, chunk[1]:gsub("[^\128-\191]", ""))
  end
  return n
end

return function(keys, width, all)
  local shown = vim.tbl_filter(function(key)
    return all or key.short
  end, keys)
  shown[#shown + 1] = { "g?", all and "fewer keys" or "all keys" }
  local rows, row = {}, {}
  for _, key in ipairs(shown) do
    local item = { { key[1], "HelptoolsKey" }, { " " .. key[2], "Comment" } }
    if #row > 0 and cells(row) + 3 + cells(item) > width then
      rows[#rows + 1], row = row, {}
    end
    if #row > 0 then
      row[#row + 1] = { "   " }
    end
    vim.list_extend(row, item)
  end
  rows[#rows + 1] = row
  return rows
end
