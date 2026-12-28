local dims = require("pantry.focus.dims")
local ranges = require("pantry.focus.core.ranges")

local M = {}

local dim = function(ns, buf, row)
  vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
    end_row = row + 1,
    end_col = 0,
    hl_group = "PantryFocusDim",
    ephemeral = true,
  })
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
        for row = top, above_last do
          dim(ns, buf, row)
        end
        for row = below_first, bottom do
          dim(ns, buf, row)
        end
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
