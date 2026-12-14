local keys = require("pantry.keytools.core.keys")
local labels = require("pantry.keytools.core.menu.labels")
local prefixes = require("pantry.keytools.core.menu.prefixes")
local reader = require("pantry.keytools.core.menu.reader")

local M = {}

local MENU_MODES = { n = true, x = true, o = true }

M.new = function(ports, options)
  local menu = {}
  local tables = {}
  local due
  local labelled = labels.new(options.labels, ports.typed)

  local table_for = function(mode, buffer)
    local id = mode .. buffer
    tables[id] = tables[id] or keys.table(labelled(mode, ports.records(mode, buffer)))
    return tables[id]
  end

  local by_typed_keys = function(written)
    local typed = {}
    for key, value in pairs(written) do
      typed[ports.typed(key)] = value
    end
    return typed
  end

  local laid_out = function(rows, typed, name, view, mode)
    local laid =
      ports.layout.of(ports.values.rows(mode, typed, rows), typed, name or ports.values.name(mode, typed), view)
    view.page, view.selected, view.chosen = laid.page, laid.selected, laid.chosen
    return laid
  end

  local follow = reader.new({
    key_table = function(mode)
      local buffer = ports.buffer()
      local found = table_for(mode, buffer)
      return {
        follow = function(prefix_keys)
          return found.follow(mode, prefix_keys, buffer)
        end,
      }
    end,
    -- A delayed menu is laid out outside getchar, where a plugin's text object still finds its mapping.
    read_key = function()
      local shown = due
      due = nil
      if not shown then
        return ports.read_key()
      end
      return ports.read_key_after(shown.ms, function()
        ports.show(laid_out(shown.rows, shown.keys, shown.name, shown.view, shown.mode))
      end)
    end,
    waiting = ports.waiting,
    show = function(...)
      ports.show(laid_out(...))
    end,
    show_after = function(ms, rows, typed, name, view, mode)
      due = { ms = ms, rows = rows, keys = typed, name = name, view = view, mode = mode }
      return function()
        due = nil
      end
    end,
    choices = ports.values.choices,
    hide = ports.hide,
    run = ports.run,
    pass = ports.pass,
    again = ports.again,
    jump = ports.jump,
    replaying = ports.replaying,
    leader = function()
      return ports.typed(ports.leader() or "\\")
    end,
    pause = options.pause,
    settle = options.settle,
    used = ports.used,
    usage = ports.usage,
    order = options.order,
    groups = by_typed_keys(options.groups),
    icons = by_typed_keys(options.icons),
    sticky = by_typed_keys(vim.iter(options.sticky or {}):fold({}, function(set, key)
      set[key] = true
      return set
    end)),
  }).follow

  menu.follow = follow

  menu.prefixes = function()
    local specs = {}
    local exclude = vim.tbl_map(ports.typed, options.exclude)
    for _, mode in ipairs(options.modes) do
      if MENU_MODES[mode] then
        for _, key in ipairs(prefixes.of(keys.table(labelled(mode, ports.records(mode))), mode, exclude)) do
          specs[#specs + 1] = { mode = mode, key = key }
        end
      end
    end
    for _, spec in ipairs(ports.values.prefixes) do
      specs[#specs + 1] = not vim.list_contains(exclude, spec.key) and spec or nil
    end
    return specs
  end

  menu.forget = function()
    tables = {}
  end

  return menu
end

return M
