local measure = require("pantry.linelimit.measure")
local limit = require("pantry.linelimit.limit")
local window = require("pantry.linelimit.window")

local M = {}

local ns = vim.api.nvim_create_namespace("pantry.linelimit")
local views = {}

local screen_width = function(win, row)
  return vim.fn.virtcol({ row + 1, "$" }, false, win) - 1
end

local draw = function(win, buf, row, found, view)
  if found.over then
    vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
      virt_text = { { "+" .. found.over, "PantryLineLimitOver" } },
      virt_text_pos = "eol",
      -- Neovim places the lowest priority first, so the count stays beside the line it measures.
      priority = 2,
      ephemeral = true,
    })
  elseif found.mark >= view.leftcol and screen_width(win, row) <= found.mark then
    vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
      virt_text = { { "│", "PantryLineLimit" } },
      virt_text_win_col = found.mark - view.leftcol,
      ephemeral = true,
    })
  end
end

local settings_of = function(win, buf, opts)
  return {
    colorcolumn = window.colorcolumn(win),
    textwidth = vim.bo[buf].textwidth,
    editorconfig_max = (vim.b[buf].editorconfig or {}).max_line_length,
    filetype_limit = opts.filetypes[vim.bo[buf].filetype],
  }
end

M.attach = function(opts)
  vim.api.nvim_set_decoration_provider(ns, {
    on_win = function(_, win, buf)
      local max = window.managed(win, opts) and limit(settings_of(win, buf, opts))
      views[win] = max and { limit = max, leftcol = vim.fn.getwininfo(win)[1].leftcol, tabstop = vim.bo[buf].tabstop }
        or nil
      return views[win] ~= nil
    end,
    on_line = function(_, win, buf, row)
      local view = views[win]
      local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
      local found = line and measure(line, view.limit, opts.near, view.tabstop)
      if found then
        draw(win, buf, row, found, view)
      end
    end,
  })
end

M.detach = function()
  vim.api.nvim_set_decoration_provider(ns, {})
  views = {}
end

return M
