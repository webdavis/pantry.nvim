local Report = require("pantry.keytools.report")
local config = require("pantry.keytools.config")
local health = require("pantry.keytools.health")
local key_table = require("pantry.keytools.key_table")
local keymaps = require("pantry.keytools.adapters.keymaps")
local recorder = require("pantry.keytools.adapters.recorder")
local replaced = require("pantry.keytools.checks.replaced")
local undescribed = require("pantry.keytools.checks.undescribed")
local wait = require("pantry.keytools.checks.wait")

local M = {}

local options = config.resolve({})
local enabled = false
local snapshot

local current = function()
  return key_table.new(keymaps.read(options.modes, vim.api.nvim_get_current_buf()))
end
local report = Report.new(current, { undescribed, wait })

local as_set = function(record)
  return { mode = record.mode, keys = table.concat(record.keys), buffer = record.buffer, source = record.source }
end

local findings = function()
  local found = report(options.modes, vim.api.nvim_get_current_buf())
  local now = current()
  for _, mode in ipairs(options.modes) do
    vim.list_extend(found, replaced.findings(snapshot, now, mode))
  end
  return found
end

M.setup = function(opts)
  options = config.resolve(opts)
  recorder.stop()
  local existing = keymaps.read(options.modes)
  snapshot = key_table.new(existing)
  if options.record then
    recorder.start(vim.tbl_map(as_set, existing))
  end
  enabled = true
end

M.disable = function()
  recorder.stop()
  snapshot = nil
  enabled = false
end

M.is_enabled = function()
  return enabled
end

M.health = function()
  health.write(vim.health, { "replaced", "undescribed", "wait" }, enabled and findings() or nil)
end

return M
