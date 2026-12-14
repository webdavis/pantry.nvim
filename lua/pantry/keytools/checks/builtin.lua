local M = {}

M.new = function(builtins)
  local check = {}

  check.findings = function(key_table, mode, buffer)
    local own = {}
    for _, record in ipairs(builtins) do
      if record.mode == mode then
        own[table.concat(record.keys)] = record.desc
      end
    end
    local findings = {}
    for _, record in ipairs(key_table.records(mode, buffer)) do
      local written = table.concat(record.keys)
      if own[written] then
        findings[#findings + 1] = {
          check = "builtin",
          mode = mode,
          keys = written,
          message = ("%s takes over Neovim's own key: %s"):format(written, own[written]),
        }
      end
    end
    return findings
  end

  return check
end

return M
