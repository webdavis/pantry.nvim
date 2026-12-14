local undescribed = require("pantry.keytools.checks.undescribed")
local wait = require("pantry.keytools.checks.wait")

local M = {}

local checks = { undescribed, wait }

local in_order = function(a, b)
  if a.check ~= b.check then
    return a.check < b.check
  end
  if a.mode ~= b.mode then
    return a.mode < b.mode
  end
  return a.keys < b.keys
end

M.new = function(read_key_table)
  return function(modes, buffer)
    local key_table = read_key_table()
    local findings = {}
    for _, mode in ipairs(modes) do
      for _, check in ipairs(checks) do
        vim.list_extend(findings, check.findings(key_table, mode, buffer))
      end
    end
    table.sort(findings, in_order)
    return findings
  end
end

return M
