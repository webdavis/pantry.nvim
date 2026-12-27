local all_key = require("pantry.keytools.adapters.all_key")
local changes = require("pantry.keytools.adapters.changes")
local prefix = require("pantry.keytools.adapters.prefix")

local M = {}

local menu_for = function(options, counts, records)
  local core_popup = require("pantry.keytools.core.popup")
  local input = require("pantry.keytools.adapters.input")
  local jump = require("pantry.keytools.adapters.jump")
  local marks = require("pantry.keytools.adapters.marks")
  local menu = require("pantry.keytools.core.menu")
  local notation = require("pantry.keytools.adapters.notation")
  local open_things = require("pantry.keytools.adapters.open_things")
  local popup = require("pantry.keytools.adapters.popup")
  local recorder = require("pantry.keytools.adapters.recorder")
  local registers = require("pantry.keytools.adapters.registers")
  local runner = require("pantry.keytools.adapters.runner")
  local spelling = require("pantry.keytools.adapters.spelling")
  local taken = require("pantry.keytools.adapters.taken")
  local values = require("pantry.keytools.core.values")
  return menu.new({
    records = records,
    typed = notation.typed,
    buffer = vim.api.nvim_get_current_buf,
    layout = core_popup.layout({
      cells = vim.fn.strdisplaywidth,
      groups = options.order.groups,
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
  local prefix_menu
  local built = function()
    prefix_menu = prefix_menu or menu_for(options, counts, records)
    return prefix_menu
  end
  prefix.enable({}, function(mode, key)
    built().follow(mode, key, vim.v.count, vim.v.register)
  end)
  local refresh = function()
    built().forget()
    prefix.update(built().prefixes())
  end
  M.refresh = refresh
  changes.watch(function()
    if prefix_menu then
      prefix_menu.forget()
    end
  end, refresh)
  -- The prefix keys are installed before any key typed after setup is handled, because typed keys queue behind this.
  vim.schedule(function()
    if M.refresh == refresh then
      refresh()
    end
  end)
  if options.all then
    all_key.set(options.all, function()
      built().follow("n", nil)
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
  local runner = package.loaded["pantry.keytools.adapters.runner"]
  local popup = package.loaded["pantry.keytools.adapters.popup"]
  if runner then
    runner.disable()
  end
  if popup then
    popup.hide()
  end
end

return M
