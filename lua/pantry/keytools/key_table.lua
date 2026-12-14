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
    local entries, by_key = {}, {}
    for _, record in ipairs(records) do
      if record.mode == mode and #record.keys > #prefix and starts_with(record.keys, prefix) then
        local key = record.keys[#prefix + 1]
        local entry = by_key[key]
        if not entry then
          entry = { key = key, longer = false }
          by_key[key] = entry
          entries[#entries + 1] = entry
        end
        if #record.keys == #prefix + 1 then
          entry.mapping = record
        else
          entry.longer = true
        end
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
