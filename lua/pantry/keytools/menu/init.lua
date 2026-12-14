local changes = require("pantry.keytools.adapters.changes")
local input = require("pantry.keytools.adapters.input")
local key_table = require("pantry.keytools.key_table")
local label = require("pantry.keytools.label")
local layout = require("pantry.keytools.layout")
local menu_keys = require("pantry.keytools.adapters.menu_keys")
local popup = require("pantry.keytools.adapters.popup")
local prefix = require("pantry.keytools.adapters.prefix")
local prefixes = require("pantry.keytools.prefixes")
local reader = require("pantry.keytools.reader")
local runner = require("pantry.keytools.adapters.runner")
local taken = require("pantry.keytools.adapters.taken")

local M = {}

local tables = {}

local table_for = function(mode, buffer)
  local id = mode .. buffer
  tables[id] = tables[id] or key_table.new(menu_keys.read(mode, buffer))
  return tables[id]
end

local by_typed_keys = function(written)
  local typed = {}
  for keys, value in pairs(written) do
    typed[menu_keys.typed(keys)] = value
  end
  return typed
end

local reader_for = function(options, counts)
  local popup_layout = layout.new({
    cells = vim.fn.strdisplaywidth,
    label = label.new(options.symbols),
    room = function()
      return math.floor(vim.o.lines * 9 / 10) - 2
    end,
  })
  local laid_out = function(rows, keys, name, view)
    local laid = popup_layout.of(taken.rows(rows), keys, name, view)
    view.page = laid.page
    return laid
  end
  local due
  return reader.new({
    key_table = function(mode)
      local buffer = vim.api.nvim_get_current_buf()
      local keys = table_for(mode, buffer)
      return {
        follow = function(prefix_keys)
          return keys.follow(mode, prefix_keys, buffer)
        end,
      }
    end,
    -- A delayed menu is laid out outside getchar, where a plugin's text object still finds its mapping.
    read_key = function()
      local shown = due
      due = nil
      if not shown then
        return input.read_key()
      end
      return input.read_key_after(shown.ms, function()
        popup.show(laid_out(shown.rows, shown.keys, shown.name, shown.view))
      end)
    end,
    waiting = input.waiting,
    show = function(...)
      popup.show(laid_out(...))
    end,
    show_after = function(ms, rows, keys, name, view)
      due = { ms = ms, rows = rows, keys = keys, name = name, view = view }
      return function()
        due = nil
      end
    end,
    hide = popup.hide,
    run = runner.run,
    pass = runner.pass,
    replaying = function()
      return vim.fn.reg_executing() ~= ""
    end,
    leader = function()
      return menu_keys.typed(vim.g.mapleader or "\\")
    end,
    pause = options.pause,
    settle = options.settle,
    used = counts.add,
    usage = counts.of,
    order = options.order,
    groups = by_typed_keys(options.groups),
    icons = by_typed_keys(options.icons),
  })
end

local prefix_keys = function(options)
  local specs = {}
  local exclude = vim.tbl_map(menu_keys.typed, options.exclude)
  for _, mode in ipairs(options.modes) do
    if mode == "n" or mode == "x" or mode == "o" then
      for _, key in ipairs(prefixes.of(key_table.new(menu_keys.read(mode)), mode, exclude)) do
        specs[#specs + 1] = { mode = mode, key = key }
      end
    end
  end
  return specs
end

M.start = function(options, counts)
  local follow = reader_for(options, counts).follow
  prefix.enable(prefix_keys(options), function(mode, key)
    follow(mode, key, vim.v.count, vim.v.register)
  end)
  M.refresh = function()
    tables = {}
    prefix.update(prefix_keys(options))
  end
  changes.watch(M.refresh)
end

M.refresh = function() end
local idle = M.refresh

M.stop = function()
  changes.stop()
  M.refresh, tables = idle, {}
  prefix.disable()
  runner.disable()
  popup.hide()
end

return M
