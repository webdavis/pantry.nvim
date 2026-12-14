local M = {}

M.find = function(entries, key)
  for _, entry in ipairs(entries) do
    if entry.key == key then
      return entry
    end
  end
end

M.neovims_own = function(record)
  return record.id == nil
end

M.operator = function(entry)
  return entry ~= nil and entry.mapping ~= nil and M.neovims_own(entry.mapping) and entry.mapping.arg == "motion"
end

M.merged = function(entries, more)
  local all, by_key = {}, {}
  for _, entry in ipairs(vim.list_extend({ unpack(entries) }, more)) do
    local seen = by_key[entry.key]
    if seen then
      seen.mapping, seen.longer = seen.mapping or entry.mapping, seen.longer or entry.longer
    else
      by_key[entry.key] = { key = entry.key, mapping = entry.mapping, longer = entry.longer }
      all[#all + 1] = by_key[entry.key]
    end
  end
  table.sort(all, function(a, b)
    return a.key < b.key
  end)
  return all
end

return M
