local measure = require("pantry.linelimit.measure")
local limit = require("pantry.linelimit.limit")
local room_after = require("pantry.room")
local window = require("pantry.linelimit.window")

local M = {}

local ns = vim.api.nvim_create_namespace("pantry.linelimit")
local views = {}

local screen_width = function(win, row)
  return vim.fn.virtcol({ row + 1, "$" }, false, win) - 1
end

local fits = function(count, width, view)
  -- Neovim gives no width without the concealed text, so a window that conceals always gets the count.
  return view.conceals or #count <= room_after(width, view.width, view.wrap, view.leftcol)
end

local draw_count = function(buf, row, count, width, view)
  if fits(count, width, view) then
    vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
      virt_text = { { count, "PantryLineLimitOver" } },
      virt_text_pos = "eol",
      -- Neovim places the lowest priority first, so the count stays beside the line it measures.
      priority = 2,
      ephemeral = true,
    })
  end
end

local draw = function(win, buf, row, found, view)
  local width = screen_width(win, row)
  if found.over then
    draw_count(buf, row, "+" .. found.over, width, view)
  elseif found.mark >= view.leftcol and width <= found.mark then
    vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
      virt_text = { { "│", "PantryLineLimit" } },
      virt_text_win_col = found.mark - view.leftcol,
      -- Neovim draws the highest priority last, so the end-of-line text of other plugins covers the mark.
      priority = 0,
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

local tab_widths = function(buf)
  local widths = vim.bo[buf].vartabstop
  return widths == "" and { vim.bo[buf].tabstop } or vim.tbl_map(tonumber, vim.split(widths, ","))
end

M.attach = function(opts)
  vim.api.nvim_set_decoration_provider(ns, {
    on_win = function(_, win, buf)
      local max = window.managed(win, opts) and limit(settings_of(win, buf, opts))
      if max and vim.wo[win].colorcolumn ~= "" then
        vim.schedule(function()
          if views[win] and vim.api.nvim_win_is_valid(win) then
            window.hide_colorcolumn(win, opts)
          end
        end)
      end
      local info = max and vim.fn.getwininfo(win)[1]
      views[win] = max
          and {
            limit = max,
            leftcol = info.leftcol,
            width = info.width - info.textoff,
            wrap = vim.wo[win].wrap,
            conceals = vim.wo[win].conceallevel > 0,
            tab_widths = tab_widths(buf),
          }
        or nil
      return views[win] ~= nil
    end,
    on_line = function(_, win, buf, row)
      local view = views[win]
      local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
      local found = line and measure(line, view.limit, opts.near, view.tab_widths)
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
