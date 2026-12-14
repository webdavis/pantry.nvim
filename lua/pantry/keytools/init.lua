local Report = require("pantry.keytools.report")
local config = require("pantry.keytools.config")
local key_table = require("pantry.keytools.key_table")
local keymaps = require("pantry.keytools.adapters.keymaps")
local replaced = require("pantry.keytools.checks.replaced")

local M = {}

local options = config.resolve({})
local enabled = false
local snapshot

local current = function()
  return key_table.new(keymaps.read(options.modes, vim.api.nvim_get_current_buf()))
end
local report = Report.new(current)

local summary = function(count)
  if count == 0 then
    return "no findings"
  end
  return count == 1 and "1 finding" or ("%d findings"):format(count)
end

local counts = function()
  local buffer = vim.api.nvim_get_current_buf()
  local found = { replaced = 0, undescribed = 0, wait = 0 }
  for _, finding in ipairs(report(options.modes, buffer)) do
    found[finding.check] = found[finding.check] + 1
  end
  local now = current()
  for _, mode in ipairs(options.modes) do
    found.replaced = found.replaced + #replaced.findings(snapshot, now, mode)
  end
  return found
end

M.setup = function(opts)
  options = config.resolve(opts)
  snapshot = key_table.new(keymaps.read(options.modes))
  enabled = true
end

M.disable = function()
  snapshot = nil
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
  local found = counts()
  for _, check in ipairs({ "replaced", "undescribed", "wait" }) do
    vim.health[found[check] == 0 and "ok" or "warn"](check .. ": " .. summary(found[check]))
  end
end

return M
