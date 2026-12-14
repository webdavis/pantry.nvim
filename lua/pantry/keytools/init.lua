local Report = require("pantry.keytools.report")
local builtin = require("pantry.keytools.checks.builtin")
local builtin_keys = require("pantry.keytools.builtin_keys")
local cli = require("pantry.keytools.adapters.cli")
local clash = require("pantry.keytools.checks.clash")
local config = require("pantry.keytools.config")
local free = require("pantry.keytools.checks.free")
local health = require("pantry.keytools.health")
local index = require("pantry.keytools.adapters.index")
local key_table = require("pantry.keytools.key_table")
local keymaps = require("pantry.keytools.adapters.keymaps")
local owner = require("pantry.keytools.owner")
local plugins = require("pantry.keytools.adapters.plugins")
local recorder = require("pantry.keytools.adapters.recorder")
local replaced = require("pantry.keytools.checks.replaced")
local sequence = require("pantry.keytools.sequence")
local undescribed = require("pantry.keytools.checks.undescribed")
local wait = require("pantry.keytools.checks.wait")

local M = {}

local options = config.resolve({})
local enabled = false
local snapshot, builtins
local candidates = vim.split("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", "")

local current = function(buffer)
  return key_table.new(keymaps.read(options.modes, buffer))
end

local as_set = function(record)
  return { mode = record.mode, keys = table.concat(record.keys), buffer = record.buffer, source = record.source }
end

local findings = function(buffer)
  builtins = builtins or builtin_keys.read(index.lines())
  local now = current(buffer)
  local report = Report.new(function()
    return now
  end, { builtin.new(builtins, plugins.roots().runtime), undescribed, wait })
  local found = report(options.modes, buffer)
  for _, mode in ipairs(snapshot and options.modes or {}) do
    vim.list_extend(found, replaced.findings(snapshot, now, mode))
  end
  return vim.list_extend(found, options.record and clash.findings(recorder.sets()) or {})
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

M.keys = function(buffer)
  local roots = plugins.roots()
  return vim.tbl_map(function(record)
    return vim.tbl_extend("force", record, { owner = owner.name(record.source, roots) })
  end, keymaps.read(options.modes, buffer))
end

M.findings = findings

M.free = function(mode, prefix)
  local buffer = vim.api.nvim_get_current_buf()
  local keys = key_table.new(keymaps.read({ mode }, buffer))
  return free.keys(keys, mode, sequence.split(prefix), candidates, buffer)
end

M.lint = function()
  local count = cli.print(findings(vim.api.nvim_get_current_buf()), options.lint, cli.stdout)
  cli.exit(count)
  return count
end

M.health = function()
  local found = enabled and findings(vim.api.nvim_get_current_buf()) or nil
  local checks = options.record and { "builtin", "clash", "replaced", "undescribed", "wait" }
    or { "builtin", "replaced", "undescribed", "wait" }
  health.write(vim.health, checks, found)
end

return M
