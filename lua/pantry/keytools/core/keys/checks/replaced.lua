local M = {}

local by_keys = function(key_table, mode, buffer)
  local found = {}
  for _, record in ipairs(key_table.records(mode, buffer)) do
    found[table.concat(record.keys)] = record
  end
  return found
end

local origin = function(record)
  return ("%s from %s"):format(record.id or "?", record.source or "?")
end

M.findings = function(earlier, later, mode, buffer)
  local before = by_keys(earlier, mode, buffer)
  local findings = {}
  for _, record in ipairs(later.records(mode, buffer)) do
    local written = table.concat(record.keys)
    local old = before[written]
    if old and (old.id ~= record.id or old.source ~= record.source) then
      findings[#findings + 1] = {
        check = "replaced",
        mode = mode,
        keys = written,
        source = record.source,
        message = ("%s was %s, now %s"):format(written, origin(old), origin(record)),
      }
    end
  end
  return findings
end

return M
