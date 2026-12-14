local changes = require("pantry.keytools.adapters.changes")
local core_popup = require("pantry.keytools.core.popup")
local index = require("pantry.keytools.adapters.index")
local input = require("pantry.keytools.adapters.input")
local keymaps = require("pantry.keytools.adapters.keymaps")
local keys = require("pantry.keytools.core.keys")
local menu = require("pantry.keytools.core.menu")
local menu_keys = require("pantry.keytools.adapters.menu_keys")
local plugins = require("pantry.keytools.adapters.plugins")
local popup = require("pantry.keytools.adapters.popup")
local prefix = require("pantry.keytools.adapters.prefix")
local runner = require("pantry.keytools.adapters.runner")
local taken = require("pantry.keytools.adapters.taken")

local M = {}

local menu_for = function(options, counts)
  return menu.new({
    records = keys.menu_records({
      read = keymaps.read,
      roots = plugins.roots,
      index_lines = index.lines,
      typed = menu_keys.typed,
      prefix_desc = prefix.desc,
    }),
    typed = menu_keys.typed,
    buffer = vim.api.nvim_get_current_buf,
    layout = core_popup.layout({
      cells = vim.fn.strdisplaywidth,
      symbols = options.symbols,
      room = function()
        return math.floor(vim.o.lines * 9 / 10) - 2
      end,
    }),
    taken = taken.rows,
    read_key = input.read_key,
    read_key_after = input.read_key_after,
    waiting = input.waiting,
    show = popup.show,
    hide = popup.hide,
    run = runner.run,
    pass = runner.pass,
    replaying = function()
      return vim.fn.reg_executing() ~= ""
    end,
    leader = function()
      return vim.g.mapleader
    end,
    used = counts.add,
    usage = counts.of,
  }, options)
end

M.start = function(options, counts)
  local prefix_menu = menu_for(options, counts)
  prefix.enable(prefix_menu.prefixes(), function(mode, key)
    prefix_menu.follow(mode, key, vim.v.count, vim.v.register)
  end)
  M.refresh = function()
    prefix_menu.forget()
    prefix.update(prefix_menu.prefixes())
  end
  changes.watch(M.refresh)
end

M.refresh = function() end
local idle = M.refresh

M.stop = function()
  changes.stop()
  M.refresh = idle
  prefix.disable()
  runner.disable()
  popup.hide()
end

return M
