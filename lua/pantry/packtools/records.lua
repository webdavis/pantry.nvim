local M = {}

M.new = function()
  local kept = {}
  local records = {}

  records.add = function(record)
    kept[#kept + 1] = record
  end

  records.slowest = function()
    local sorted = {}
    for at, record in ipairs(kept) do
      sorted[at] = record
    end
    table.sort(sorted, function(a, b)
      return a.took > b.took
    end)
    return sorted
  end

  return records
end

return M
