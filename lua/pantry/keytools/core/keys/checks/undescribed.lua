local M = {}

M.findings = function(key_table, mode, buffer)
  local findings = {}
  for _, record in ipairs(key_table.records(mode, buffer)) do
    if (record.desc or "") == "" then
      local written = table.concat(record.keys)
      findings[#findings + 1] = {
        check = "undescribed",
        mode = mode,
        keys = written,
        source = record.source,
        message = written .. " has no description",
      }
    end
  end
  return findings
end

return M
