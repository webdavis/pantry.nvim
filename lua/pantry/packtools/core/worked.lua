return function(rows)
  return not vim.iter(rows):any(function(row)
    return row.message ~= nil and not row.info
  end)
end
