local Report = require("pantry.keytools.report")
local config = require("pantry.keytools.config")
local key_table = require("pantry.keytools.key_table")
local keymaps = require("pantry.keytools.adapters.keymaps")

local M = {}

local options = config.resolve({})
local enabled = false
local report = Report.new(function()
  return key_table.new(keymaps.read(options.modes, vim.api.nvim_get_current_buf()))
end)

local summary = function(count)
  if count == 0 then
    return "no findings"
  end
  return count == 1 and "1 finding" or ("%d findings"):format(count)
end

M.setup = function(opts)
  options = config.resolve(opts)
  enabled = true
end

M.disable = function()
  enabled = false
end

M.is_enabled = function()
  return enabled
end

M.health = function()
  if not enabled then
    return vim.health.ok("keytools is set up and off")
  end
  vim.health.ok("keytools is on")
  local counts = { undescribed = 0, wait = 0 }
  for _, finding in ipairs(report(options.modes, vim.api.nvim_get_current_buf())) do
    counts[finding.check] = counts[finding.check] + 1
  end
  for _, check in ipairs({ "undescribed", "wait" }) do
    local count = counts[check]
    vim.health[count == 0 and "ok" or "warn"](check .. ": " .. summary(count))
  end
end

return M
