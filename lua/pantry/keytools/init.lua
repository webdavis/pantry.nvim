local Report = require("pantry.keytools.report")
local builtin = require("pantry.keytools.checks.builtin")
local builtin_keys = require("pantry.keytools.builtin_keys")
local cli = require("pantry.keytools.adapters.cli")
local config = require("pantry.keytools.config")
local free = require("pantry.keytools.checks.free")
local health = require("pantry.keytools.health")
local index = require("pantry.keytools.adapters.index")
local input = require("pantry.keytools.adapters.input")
local key_table = require("pantry.keytools.key_table")
local keymaps = require("pantry.keytools.adapters.keymaps")
local owner = require("pantry.keytools.owner")
local plugins = require("pantry.keytools.adapters.plugins")
local popup = require("pantry.keytools.adapters.popup")
local prefix = require("pantry.keytools.adapters.prefix")
local prefixes = require("pantry.keytools.prefixes")
local reader = require("pantry.keytools.reader")
local recorder = require("pantry.keytools.adapters.recorder")
local runner = require("pantry.keytools.adapters.runner")
local sequence = require("pantry.keytools.sequence")
local sets = require("pantry.keytools.sets")
local undescribed = require("pantry.keytools.checks.undescribed")
local wait = require("pantry.keytools.checks.wait")

local M = {}

local options = config.resolve({})
local enabled = false
local snapshot, builtins, typed_builtins

local typed = function(key)
  return vim.fn.keytrans(vim.keycode(key))
end

local menu_records = function(mode, buffer)
  builtins = builtins or builtin_keys.read(index.lines())
  typed_builtins = typed_builtins
    or vim.tbl_map(function(record)
      return vim.tbl_extend("force", record, { keys = vim.tbl_map(typed, record.keys) })
    end, builtins)
  local records = vim.tbl_filter(function(record)
    return record.desc ~= prefix.desc
  end, owner.named(keymaps.read({ mode }, buffer), plugins.roots()))
  return vim.list_extend(
    records,
    vim.tbl_filter(function(record)
      return record.mode == mode
    end, typed_builtins)
  )
end

local menu_reader = function()
  return reader.new({
    key_table = function(mode)
      local buffer = vim.api.nvim_get_current_buf()
      local keys = key_table.new(menu_records(mode, buffer))
      return {
        follow = function(prefix_keys)
          return keys.follow(mode, prefix_keys, buffer)
        end,
      }
    end,
    read_key = input.read_key,
    show = popup.show,
    show_after = popup.show_after,
    hide = popup.hide,
    run = runner.run,
    pass = runner.pass,
    replaying = function()
      return vim.fn.reg_executing() ~= ""
    end,
    leader = function()
      return typed(vim.g.mapleader or "\\")
    end,
    pause = options.pause,
  })
end

local start_menu = function()
  local follow, specs = menu_reader().follow, {}
  local exclude = vim.tbl_map(typed, options.exclude)
  for _, mode in ipairs(options.modes) do
    if mode == "n" or mode == "x" or mode == "o" then
      for _, key in ipairs(prefixes.of(key_table.new(menu_records(mode)), mode, exclude)) do
        specs[#specs + 1] = { mode = mode, key = key }
      end
    end
  end
  prefix.enable(specs, function(mode, key)
    follow(mode, key, vim.v.count, vim.v.register)
  end)
end

local stop_menu = function()
  prefix.disable()
  runner.disable()
  popup.hide()
end

local current = function(buffer)
  return key_table.new(keymaps.read(options.modes, buffer))
end

local findings = function(buffer)
  builtins = builtins or builtin_keys.read(index.lines())
  return Report.all({
    now = current(buffer),
    earlier = snapshot,
    modes = options.modes,
    buffer = buffer,
    checks = { builtin.new(builtins, plugins.roots().runtime), undescribed, wait },
    sets = options.record and recorder.sets() or nil,
  })
end

M.setup = function(opts)
  options = config.resolve(opts)
  recorder.stop()
  stop_menu()
  local existing = keymaps.read(options.modes)
  snapshot = key_table.new(existing)
  if options.record then
    recorder.start(sets.of(existing))
  end
  if options.menu then
    start_menu()
  end
  enabled = true
end

M.disable = function()
  recorder.stop()
  stop_menu()
  snapshot = nil
  enabled = false
end

M.is_enabled = function()
  return enabled
end

M.keys = function(buffer)
  return owner.named(keymaps.read(options.modes, buffer), plugins.roots())
end

M.findings = findings

M.free = function(mode, prefix)
  local buffer = vim.api.nvim_get_current_buf()
  local keys = key_table.new(keymaps.read({ mode }, buffer))
  return free.keys(keys, mode, sequence.split(prefix), free.candidates, buffer)
end

M.lint = function()
  local count = cli.print(findings(vim.api.nvim_get_current_buf()), options.lint, cli.stdout)
  cli.exit(count)
  return count
end

M.health = function()
  local found = enabled and findings(vim.api.nvim_get_current_buf()) or nil
  health.write(vim.health, Report.names(options.record), found)
end

return M
