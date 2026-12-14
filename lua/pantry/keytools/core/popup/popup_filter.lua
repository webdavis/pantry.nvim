local M = {}

M.of = function(rows, filter)
  if not filter then
    return rows
  end
  local wanted = filter:lower()
  return vim.tbl_filter(function(row)
    return (row.key .. "\0" .. (row.desc or "")):lower():find(wanted, 1, true) ~= nil
  end, rows)
end

return M
