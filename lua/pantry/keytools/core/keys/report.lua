local clash = require("pantry.keytools.core.keys.checks.clash")
local replaced = require("pantry.keytools.core.keys.checks.replaced")

local M = {}

local in_order = function(a, b)
  if a.check ~= b.check then
    return a.check < b.check
  end
  if a.mode ~= b.mode then
    return a.mode < b.mode
  end
  return a.keys < b.keys
end

M.new = function(read_key_table, checks)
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

M.names = function(recording)
  return recording and { "builtin", "clash", "replaced", "undescribed", "wait" }
    or { "builtin", "replaced", "undescribed", "wait" }
end

M.all = function(run)
  local found = M.new(function()
    return run.now
  end, run.checks)(run.modes, run.buffer)
  for _, mode in ipairs(run.earlier and run.modes or {}) do
    vim.list_extend(found, replaced.findings(run.earlier, run.now, mode))
  end
  return vim.list_extend(found, run.sets and clash.findings(run.sets, run.allowed) or {})
end

return M
