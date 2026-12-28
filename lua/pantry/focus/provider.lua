local dims = require("pantry.focus.dims")
local ranges = require("pantry.focus.core.ranges")

local M = {}

local dim = function(ns, buf, first, last)
  if first <= last then
    vim.api.nvim_buf_set_extmark(buf, ns, first, 0, {
      end_row = last + 1,
      end_col = 0,
      hl_group = "PantryFocusDim",
      ephemeral = true,
    })
  end
end

M.new = function(lit_range)
  local provider = {}
  local ns = vim.api.nvim_create_namespace("pantry.focus")

  provider.attach = function()
    vim.api.nvim_set_decoration_provider(ns, {
      on_win = function(_, win, buf, top, bottom)
        if not dims(win, buf) then
          return false
        end
        local above_last, below_first = ranges.dim_bounds(lit_range(win, buf), top, bottom)
        dim(ns, buf, top, above_last)
        dim(ns, buf, below_first, bottom)
        return false
      end,
    })
  end

  provider.detach = function()
    vim.api.nvim_set_decoration_provider(ns, {})
  end

  return provider
end

return M
