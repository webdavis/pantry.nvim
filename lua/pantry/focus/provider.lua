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

-- A closed fold shows only its first line, so that line is lit when any line in the fold is.
local first_shown = function(win, row)
  local start = vim.api.nvim_win_call(win, function()
    return vim.fn.foldclosed(row + 1)
  end)
  return start > 0 and start - 1 or row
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
        local lit = lit_range(win, buf)
        local shown = { first = first_shown(win, lit.first), last = lit.last }
        local above_last, below_first = ranges.dim_bounds(shown, top, bottom)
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
