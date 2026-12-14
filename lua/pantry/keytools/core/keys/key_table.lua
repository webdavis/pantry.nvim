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

  key_table.records = function(mode, buffer)
    local found, at = {}, {}
    for _, record in ipairs(records) do
      if record.mode == mode and (record.buffer == nil or record.buffer == buffer) then
        local written = table.concat(record.keys, "\0")
        local index = at[written]
        if not index then
          found[#found + 1] = record
          at[written] = #found
        elseif record.buffer then
          found[index] = record
        end
      end
    end
    return found
  end

  key_table.follow = function(mode, prefix, buffer)
    local entries, by_key = {}, {}
    for _, record in ipairs(key_table.records(mode, buffer)) do
      if #record.keys > #prefix and starts_with(record.keys, prefix) then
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
