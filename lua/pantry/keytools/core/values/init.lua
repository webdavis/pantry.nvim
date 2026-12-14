local M = {}

M.new = function(ports)
  local values = {}

  values.rows = function(_, _, rows)
    return vim.tbl_map(function(row)
      return row.object and vim.tbl_extend("force", row, { value = ports.taken(row.object) }) or row
    end, rows)
  end

  return values
end

return M
