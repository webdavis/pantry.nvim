local cli = require("pantry.keytools.adapters.cli")
local config = require("pantry.keytools.config")
local counting = require("pantry.keytools.counting")
local index = require("pantry.keytools.adapters.index")
local hints = require("pantry.keytools.core.hints")
local hint_line = require("pantry.keytools.adapters.hint_line")
local keys = require("pantry.keytools.core.keys")
local keymaps = require("pantry.keytools.adapters.keymaps")
local menu = require("pantry.keytools.menu")
local notation = require("pantry.keytools.adapters.notation")
local plugins = require("pantry.keytools.adapters.plugins")
local prefix = require("pantry.keytools.adapters.prefix")
local recent = require("pantry.keytools.recent")
local recorder = require("pantry.keytools.adapters.recorder")

local M = {}

local options = config.resolve({})
local enabled = false
local added = {}

local checker = keys.checker({
  read = keymaps.read,
  capture = keymaps.capture,
  records = keymaps.records,
  index_lines = index.lines,
  roots = plugins.roots,
  record = recorder.start,
  recorded = recorder.sets,
  typed = notation.typed,
})

local menu_records = keys.menu_records({
  read = keymaps.read,
  roots = plugins.roots,
  index_lines = index.lines,
  typed = notation.typed,
  prefix_desc = prefix.desc,
})

local findings = function(buffer)
  return checker.findings(options, buffer)
end

M.toggle = function(written, state)
  config.toggle(written, state)
  added[written] = state
  options.toggles[written] = state
end

M.setup = function(opts)
  options = config.resolve(opts)
  options.toggles = vim.tbl_extend("force", added, options.toggles)
  recorder.stop()
  menu.stop()
  counting.stop()
  hint_line.stop()
  checker.start(options)
  counting.start(options.usage)
  recent.start()
  if options.menu then
    counting.watch()
    menu.start(options, counting, menu_records)
  end
  if options.hints then
    hint_line.watch(M.hint, vim.schedule)
  end
  enabled = true
end

M.disable = function()
  recorder.stop()
  menu.stop()
  counting.stop()
  hint_line.stop()
  recent.stop()
  checker.stop()
  enabled = false
end

M.refresh = function()
  menu.refresh()
end

M.history = function()
  return recent.entries(vim.api.nvim_get_current_buf(), menu_records)
end

M.hint = function(command)
  return hints.find(command, keymaps.read({ "n" }, vim.api.nvim_get_current_buf()))
end

M.is_enabled = function()
  return enabled
end

M.keys = function(buffer)
  return checker.owned(options.modes, buffer)
end

M.usage = function(buffer)
  return counting.listed(keymaps.read(options.modes, buffer))
end

M.findings = findings

M.free = function(mode, prefix)
  return checker.free(mode, prefix, vim.api.nvim_get_current_buf())
end

M.lint = function()
  local count = cli.print(findings(vim.api.nvim_get_current_buf()), options.lint, cli.stdout)
  cli.exit(count)
  return count
end

M.health = function()
  local found = enabled and findings(vim.api.nvim_get_current_buf()) or nil
  checker.health(vim.health, options, found)
end

return M
