local between = require("pantry.clipboard.range").between
local copy = require("pantry.clipboard.copy")

local M = {}

local into_clipboard = function(event)
  return event.operator == "y" and event.regname == "+"
end

M.announce = function(event, notify, width, failure)
  if not into_clipboard(event) then
    return
  end
  if failure then
    notify("Not copied: " .. failure, vim.log.levels.WARN)
  else
    local copied = { text = table.concat(event.regcontents, "\n"), regtype = event.regtype }
    notify(copy.notice(copied, width), vim.log.levels.INFO)
  end
end

M.range = function(event, from, to)
  if into_clipboard(event) then
    return between(from, to, event.regtype)
  end
end

local group = "pantry.clipboard.operator"

M.cancel = function()
  pcall(vim.api.nvim_del_augroup_by_name, group)
end

M.start = function(deps)
  local id = vim.api.nvim_create_augroup(group, {})
  vim.api.nvim_create_autocmd("ModeChanged", {
    group = id,
    pattern = "no*:*",
    callback = function()
      if not vim.startswith(vim.v.event.new_mode, "no") then
        M.cancel()
      end
    end,
  })
  vim.api.nvim_create_autocmd("TextYankPost", {
    group = id,
    callback = function(args)
      M.cancel()
      local event = vim.v.event
      local failure = deps.failure()
      M.announce(event, deps.notify, deps.width(), failure)
      if not failure then
        deps.flash(args.buf, M.range(event, vim.fn.getpos("'["), vim.fn.getpos("']")))
      end
    end,
  })
  deps.forget_failure()
  return '"+y'
end

return M
