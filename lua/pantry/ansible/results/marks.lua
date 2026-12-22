local fit = require("pantry.ansible.results.core.room")

local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.ansible.results")

local room = function(win, buf, row)
  local info = vim.fn.getwininfo(win)[1]
  local width = info.width - info.textoff
  local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
  return fit(width, vim.fn.strdisplaywidth(line), vim.wo[win].wrap)
end

M.start = function(lookup)
  vim.api.nvim_set_decoration_provider(namespace, {
    on_win = function(_, _, buf)
      return lookup.has(buf)
    end,
    on_line = function(_, win, buf, row)
      local space = room(win, buf, row)
      local badge = lookup.badge(buf, row + 1, space)
      if badge then
        -- Right-aligned after other text at the end of the line. A higher priority lays it out after that text, so
        -- neither hides the other.
        vim.api.nvim_buf_set_extmark(buf, namespace, row, 0, {
          virt_text = badge,
          virt_text_pos = "eol_right_align",
          priority = 10000,
          hl_mode = "combine",
          ephemeral = true,
        })
      end
    end,
  })
end

M.stop = function()
  vim.api.nvim_set_decoration_provider(namespace, {})
end

M.redraw = function()
  vim.api.nvim__redraw({ valid = false, flush = true })
end

return M
