local between = require("pantry.clipboard.range").between

local M = {}

local group = "pantry.clipboard.paste"

-- A put from the . register fires its event before the text lands, so its marks point at the old text.
local adds_known_text = function(event)
  return event.regname ~= "." and table.concat(event.regcontents) ~= ""
end

M.stop = function()
  pcall(vim.api.nvim_del_augroup_by_name, group)
end

M.start = function(flash)
  if vim.fn.exists("##TextPutPost") == 0 then
    return
  end
  vim.api.nvim_create_autocmd("TextPutPost", {
    group = vim.api.nvim_create_augroup(group, {}),
    callback = function(args)
      local event = vim.v.event
      if vim.bo[args.buf].buftype == "terminal" or not adds_known_text(event) then
        return
      end
      flash(args.buf, between(vim.fn.getpos("'["), vim.fn.getpos("']"), event.regtype))
    end,
  })
end

return M
