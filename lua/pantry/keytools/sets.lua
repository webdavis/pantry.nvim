local M = {}

M.of = function(records)
  return vim.tbl_map(function(record)
    return { mode = record.mode, keys = table.concat(record.keys), buffer = record.buffer, source = record.source }
  end, records)
end

return M
