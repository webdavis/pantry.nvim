local M = {}

M.new = function(groups, icons)
  local icon_of = function(keys)
    for last = #keys, 1, -1 do
      local icon = icons[table.concat(keys, "", 1, last)]
      if icon then
        return icon
      end
    end
  end

  return function(keys, rows)
    for _, row in ipairs(rows) do
      local name = row.kind ~= "mapping" and groups[table.concat(keys) .. row.key]
      row.desc = name or row.desc
      local longer = { unpack(keys) }
      longer[#longer + 1] = row.key
      row.icon = icon_of(longer)
    end
    return rows
  end
end

return M
