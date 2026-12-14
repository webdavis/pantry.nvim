local cli = require("pantry.keytools.adapters.cli")
local config = require("pantry.keytools.config")
local counting = require("pantry.keytools.counting")
local index = require("pantry.keytools.adapters.index")
local hints = require("pantry.keytools.core.hints")
local hint_line = require("pantry.keytools.adapters.hint_line")
local keys = require("pantry.keytools.core.keys")
local keymaps = require("pantry.keytools.adapters.keymaps")
local menu = require("pantry.keytools.menu")
local menu_keys = require("pantry.keytools.adapters.menu_keys")
local plugins = require("pantry.keytools.adapters.plugins")
local recent = require("pantry.keytools.recent")
local recorder = require("pantry.keytools.adapters.recorder")

local M = {}

local options = config.resolve({})
local enabled = false
local snapshot, builtins

local current = function(buffer)
  return keys.table(keymaps.read(options.modes, buffer))
end

local findings = function(buffer)
  builtins = builtins or keys.builtins(index.lines())
  return keys.report({
    now = current(buffer),
    earlier = snapshot,
    modes = options.modes,
    buffer = buffer,
    checks = keys.checks(builtins, plugins.roots().runtime),
    sets = options.record and recorder.sets() or nil,
    allowed = vim.iter(options.allow):fold({}, function(allowed, written)
      allowed[menu_keys.typed(written)] = true
      return allowed
    end),
  })
end

M.setup = function(opts)
  options = config.resolve(opts)
  recorder.stop()
  menu.stop()
  counting.stop()
  hint_line.stop()
  local existing = keymaps.read(options.modes)
  snapshot = keys.table(existing)
  if options.record then
    recorder.start(keys.first_sets(existing))
  end
  counting.start(options.usage)
  recent.start()
  if options.menu then
    counting.watch()
    menu.start(options, counting)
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
  snapshot = nil
  enabled = false
end

M.refresh = function()
  menu.refresh()
end

M.history = function()
  return recent.entries(vim.api.nvim_get_current_buf())
end

M.hint = function(command)
  return hints.find(command, keymaps.read({ "n" }, vim.api.nvim_get_current_buf()))
end

M.is_enabled = function()
  return enabled
end

M.keys = function(buffer)
  return keys.named(keymaps.read(options.modes, buffer), plugins.roots())
end

M.usage = function(buffer)
  return counting.listed(keymaps.read(options.modes, buffer))
end

M.findings = findings

M.free = function(mode, prefix)
  local buffer = vim.api.nvim_get_current_buf()
  return keys.free(keys.table(keymaps.read({ mode }, buffer)), mode, prefix, buffer)
end

M.lint = function()
  local count = cli.print(findings(vim.api.nvim_get_current_buf()), options.lint, cli.stdout)
  cli.exit(count)
  return count
end

M.health = function()
  local found = enabled and findings(vim.api.nvim_get_current_buf()) or nil
  keys.write_health(vim.health, keys.check_names(options.record), found)
end

return M
