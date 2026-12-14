local M = {}

M.findings = function(key_table, mode, buffer)
  local findings = {}
  for _, record in ipairs(key_table.records(mode, buffer)) do
    if #key_table.follow(mode, record.keys, buffer) > 0 then
      local written = table.concat(record.keys)
      findings[#findings + 1] = {
        check = "wait",
        mode = mode,
        keys = written,
        source = record.source,
        message = written .. " waits for the next key because longer mappings start with it",
      }
    end
  end
  return findings
end

return M
