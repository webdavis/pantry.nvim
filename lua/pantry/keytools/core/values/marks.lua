local M = {}

M.rows = function(marks)
  return vim.tbl_map(function(mark)
    local where = mark.file or mark.text:gsub("^%s+", "")
    return { key = mark.name, kind = "mapping", value = mark.line .. "  " .. where }
  end, marks)
end

return M
