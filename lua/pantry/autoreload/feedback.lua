local changes = require("pantry.autoreload.changes")

local M = {}

local defaults = { highlight = { timeout = 1500 }, notify = true }

---@class pantry.autoreload.Tools
---@field highlight fun(buf: integer, ranges: [integer, integer][], timeout: integer)
---@field notify fun(message: string)

---@param tools pantry.autoreload.Tools
---@return fun(buf: integer, old: string[], new: string[])? on_reload Nothing when every kind of feedback is off.
M.new = function(opts, tools)
  local config = vim.tbl_deep_extend("force", defaults, opts)
  if not config.highlight and not config.notify then
    return nil
  end
  return function(buf, old, new)
    local changed = changes.between(old, new)
    if config.highlight then
      tools.highlight(buf, changed.ranges, config.highlight.timeout)
    end
    local notice = config.notify and changes.notice(changed.count)
    if notice then
      tools.notify(notice)
    end
  end
end

return M
