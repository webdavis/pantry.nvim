local names = function(rows, field, keep)
  local out = {}
  for _, row in ipairs(rows or {}) do
    if keep(row) then
      out[#out + 1] = row[field]
    end
  end
  return out
end

return function(data, counts, config)
  return {
    commands = names(data.commands, "name", function(row)
      return not counts[row.name]
    end),
    settings = names(data.settings, "path", function(row)
      return row.yours == nil
    end),
    functions = names(data.functions, "name", function(row)
      return not config:find("%f[%w_]" .. row.name .. "%f[^%w_]")
    end),
  }
end
