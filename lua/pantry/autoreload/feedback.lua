local changes = require("pantry.autoreload.changes")

local M = {}

local defaults = { highlight = { timeout = 1500 }, notify = true }

local collect_ms = 50

---@class pantry.autoreload.Tools
---@field highlight fun(buf: integer, ranges: [integer, integer][], timeout: integer)
---@field notify fun(message: string)
---@field name fun(buf: integer): string
---@field width fun(): integer
---@field defer fun(callback: fun(), ms: integer): fun() Returns a function that cancels the callback.

---@param tools pantry.autoreload.Tools
---@return { reload: fun(buf: integer, old: string[], new: string[]), stop: fun() }? feedback Nothing when every kind of feedback is off.
M.new = function(opts, tools)
  local config = vim.tbl_deep_extend("force", defaults, opts)
  if not config.highlight and not config.notify then
    return nil
  end
  local files, cancel = {}, nil

  local stop = function()
    if cancel then
      cancel()
    end
    cancel, files = nil, {}
  end

  local announce = function()
    if #files == 0 then
      return
    end
    local notice = changes.notice(files, tools.width())
    stop()
    tools.notify(notice)
  end

  local collect = function(buf, count)
    files = vim.tbl_filter(function(file)
      return file.buf ~= buf
    end, files)
    table.insert(files, { buf = buf, name = tools.name(buf), count = count })
    cancel = cancel or tools.defer(announce, collect_ms)
  end

  local reload = function(buf, old, new)
    local changed = changes.between(old, new)
    if config.highlight then
      tools.highlight(buf, changed.ranges, config.highlight.timeout)
    end
    if config.notify and changed.count > 0 then
      collect(buf, changed.count)
    end
  end

  return { reload = reload, stop = stop }
end

return M
