local M = {}

local starts_with = function(keys, prefix)
  for index, key in ipairs(prefix) do
    if keys[index] ~= key then
      return false
    end
  end
  return true
end

M.new = function(records)
  local key_table = {}

  key_table.follow = function(mode, prefix)
    local entries = {}
    for _, record in ipairs(records) do
      if record.mode == mode and #record.keys == #prefix + 1 and starts_with(record.keys, prefix) then
        local key = record.keys[#prefix + 1]
        entries[#entries + 1] = { key = key, mapping = record, longer = false }
      end
    end
    table.sort(entries, function(a, b)
      return a.key < b.key
    end)
    return entries
  end

  return key_table
end

return M
