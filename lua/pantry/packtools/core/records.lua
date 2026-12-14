local M = {}

M.new = function()
  local kept = {}
  local records = {}

  records.add = function(record)
    kept[#kept + 1] = record
  end

  records.slowest = function()
    local places = {}
    for at in ipairs(kept) do
      places[at] = at
    end
    table.sort(places, function(a, b)
      if kept[a].took ~= kept[b].took then
        return kept[a].took > kept[b].took
      end
      return a < b
    end)
    local sorted = {}
    for at, place in ipairs(places) do
      sorted[at] = kept[place]
    end
    return sorted
  end

  return records
end

return M
