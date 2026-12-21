local all_key = require("pantry.keytools.adapters.all_key")
local changes = require("pantry.keytools.adapters.changes")
local core_popup = require("pantry.keytools.core.popup")
local input = require("pantry.keytools.adapters.input")
local jump = require("pantry.keytools.adapters.jump")
local marks = require("pantry.keytools.adapters.marks")
local menu = require("pantry.keytools.core.menu")
local notation = require("pantry.keytools.adapters.notation")
local open_things = require("pantry.keytools.adapters.open_things")
local popup = require("pantry.keytools.adapters.popup")
local prefix = require("pantry.keytools.adapters.prefix")
local recorder = require("pantry.keytools.adapters.recorder")
local registers = require("pantry.keytools.adapters.registers")
local runner = require("pantry.keytools.adapters.runner")
local spelling = require("pantry.keytools.adapters.spelling")
local taken = require("pantry.keytools.adapters.taken")
local values = require("pantry.keytools.core.values")

local M = {}

local menu_for = function(options, counts, records)
  return menu.new({
    records = records,
    typed = notation.typed,
    buffer = vim.api.nvim_get_current_buf,
    layout = core_popup.layout({
      cells = vim.fn.strdisplaywidth,
      symbols = options.symbols,
      room = function()
        return math.floor(vim.o.lines * 9 / 10) - 2
      end,
    }),
    values = values.new({
      taken = taken.of,
      registers = registers.list,
      marks = marks.list,
      suggestions = spelling.suggestions,
      toggles = options.toggles,
      lists = options.lists,
      buffers = open_things.buffers,
      windows = open_things.windows,
      typed = notation.typed,
    }),
    read_key = input.read_key,
    read_key_after = input.read_key_after,
    waiting = input.waiting,
    show = popup.show,
    hide = popup.hide,
    run = runner.run,
    pass = runner.pass,
    again = runner.again,
    jump = function(record)
      jump.to(record, options.record and recorder.sets() or {}, notation.typed(vim.g.mapleader or "\\"))
    end,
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

M.start = function(options, counts, records)
  local prefix_menu = menu_for(options, counts, records)
  prefix.enable({}, function(mode, key)
    prefix_menu.follow(mode, key, vim.v.count, vim.v.register)
  end)
  local refresh = function()
    prefix_menu.forget()
    prefix.update(prefix_menu.prefixes())
  end
  M.refresh = refresh
  changes.watch(prefix_menu.forget, refresh)
  -- The prefix keys are installed before any key typed after setup is handled, because typed keys queue behind this.
  vim.schedule(function()
    if M.refresh == refresh then
      refresh()
    end
  end)
  if options.all then
    all_key.set(options.all, function()
      prefix_menu.follow("n", nil)
    end)
  end
end

M.refresh = function() end
local idle = M.refresh

M.stop = function()
  changes.stop()
  all_key.del()
  M.refresh = idle
  prefix.disable()
  runner.disable()
  popup.hide()
end

return M
