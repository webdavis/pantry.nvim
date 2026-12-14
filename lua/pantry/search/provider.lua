local badge = require("pantry.search.badge")
local folds = require("pantry.search.folds")
local labels = require("pantry.search.labels")
local numbers = require("pantry.search.numbers")

local M = {}

local ns = vim.api.nvim_create_namespace("pantry.search")

M.new = function(view_of, views, closed, tops, spaces)
  local draw_badge = function(win, buf, row)
    vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
      virt_text = { { badge.text(views[win]), "PantrySearchBadge" } },
      virt_text_pos = "right_align",
      ephemeral = true,
    })
  end

  -- Laid over the end of a line a number would hide the labels there, so it goes in front of them.
  local draw_numbers = function(win, buf, row, chunks)
    local length = #vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
    for _, mark in ipairs(numbers.marks(row, views[win], length)) do
      local chunk = { mark.text, "PantrySearchNumber" }
      if mark.eol then
        table.insert(chunks, 1, chunk)
      else
        vim.api.nvim_buf_set_extmark(buf, ns, row, mark.col, {
          virt_text = { chunk },
          virt_text_pos = "overlay",
          ephemeral = true,
        })
      end
    end
  end

  local draw_marks = function(win, buf, row, opts)
    local last = closed[win][row]
    local hidden = last and folds.text(views[win].matches, row, last)
    if hidden then
      vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
        virt_text = { { " " .. hidden .. " ", "PantrySearchFold" } },
        virt_text_pos = "right_align",
        ephemeral = true,
      })
      return false
    end
    local space = spaces[win]
    local line_width = vim.fn.virtcol({ row + 1, "$" }, false, win) - 1
    local room = labels.room(line_width, space.width, space.wrap, space.leftcol)
    local chunks = labels.eol(row, views[win], opts, room) or {}
    local counted = chunks[1] ~= nil and chunks[1][2] == "PantrySearchPosition"
    if opts.numbers ~= false then
      draw_numbers(win, buf, row, chunks)
    end
    if chunks[1] then
      vim.api.nvim_buf_set_extmark(buf, ns, row, 0, { virt_text = chunks, virt_text_pos = "eol", ephemeral = true })
    end
    return counted
  end

  local draw = function(win, buf, row, opts)
    local counted = views[win].matches ~= nil and draw_marks(win, buf, row, opts)
    if row == tops[win] and opts.badge ~= false and not counted then
      draw_badge(win, buf, row)
    end
  end

  return function(opts, on_redraw)
    vim.api.nvim_set_decoration_provider(ns, {
      on_start = on_redraw,
      on_win = function(_, win, _, top, bottom)
        local seen = view_of(win, opts)
        local info = vim.fn.getwininfo(win)[1]
        views[win], tops[win] = seen, top
        spaces[win] = { width = info.width - info.textoff, wrap = vim.wo[win].wrap, leftcol = info.leftcol }
        closed[win] = seen and seen.matches and opts.folds ~= false and folds.closed(win, top, bottom) or {}
        return views[win] ~= nil
      end,
      on_range = function(_, win, buf, row, col, end_row, end_col)
        for at = col == 0 and row or row + 1, end_col == 0 and end_row - 1 or end_row do
          draw(win, buf, at, opts)
        end
      end,
    })
  end
end

M.detach = function()
  vim.api.nvim_set_decoration_provider(ns, {})
end

return M
