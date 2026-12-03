local between = require("pantry.clipboard.range").between
local copy = require("pantry.clipboard.copy")

local M = {}

local into_clipboard = function(event)
  return event.operator == "y" and event.regname == "+"
end

M.announce = function(event, notify)
  if into_clipboard(event) then
    notify("Copied: " .. copy.preview(table.concat(event.regcontents, "\n")), vim.log.levels.INFO)
  end
end

M.range = function(event, from, to)
  if into_clipboard(event) then
    return between(from, to, event.regtype)
  end
end

local group = "pantry.clipboard.operator"

M.cancel = function()
  vim.api.nvim_create_augroup(group, {})
end

M.start = function(deps)
  vim.api.nvim_create_autocmd("TextYankPost", {
    group = vim.api.nvim_create_augroup(group, {}),
    once = true,
    callback = function(args)
      local event = vim.v.event
      M.announce(event, deps.notify)
      deps.flash(args.buf, M.range(event, vim.fn.getpos("'["), vim.fn.getpos("']")))
    end,
  })
  return '"+y'
end

return M
