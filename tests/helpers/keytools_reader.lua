local core_keys = require("pantry.keytools.core.keys")

local M = {}

M.mapping = function(mode, keys, fields)
  return vim.tbl_extend("force", { mode = mode, keys = keys, id = table.concat(keys) }, fields or {})
end

M.own = function(mode, keys, fields)
  return vim.tbl_extend("force", { mode = mode, keys = keys }, fields or {})
end

M.make_sut = function(records, typed, fields)
  local log = {}
  local keys = core_keys.table(records)
  local ports = vim.tbl_extend("force", {
    key_table = function(mode)
      return {
        follow = function(prefix)
          return keys.follow(mode, prefix)
        end,
      }
    end,
    read_key = function()
      return assert(table.remove(typed, 1), "read a key nobody typed")
    end,
    show = function(rows)
      log[#log + 1] = { show = rows }
    end,
    show_after = function(ms, rows)
      log[#log + 1] = { show_after = ms, rows = rows }
      return function()
        log[#log + 1] = { cancel = true }
      end
    end,
    hide = function()
      log[#log + 1] = { hide = true }
    end,
    run = function(record, count, register, before, after)
      log[#log + 1] =
        { run = table.concat(record.keys), count = count, register = register, before = before, after = after }
    end,
    pass = function(passed, count, register)
      log[#log + 1] = { pass = table.concat(passed), count = count, register = register }
    end,
    again = function(prefix_keys)
      log[#log + 1] = { again = table.concat(prefix_keys) }
    end,
    choices = function() end,
    sticky = {},
    used = function() end,
    usage = function()
      return {}
    end,
    replaying = function()
      return false
    end,
    waiting = function()
      return false
    end,
    leader = function()
      return "<Space>"
    end,
    pause = 300,
    settle = 0,
    order = { groups = false, sort = "alpha" },
  }, fields or {})
  return require("pantry.keytools.core.menu.reader").new(ports), log
end

M.actions = function(log)
  return vim.tbl_filter(function(entry)
    return entry.show == nil and entry.show_after == nil and entry.cancel == nil
  end, log)
end

return M
