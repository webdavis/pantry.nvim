local Covered = require("pantry.sticky-context.read.covered")
local ScreenRows = require("pantry.sticky-context.read.screen_rows")
local tab_stops = require("pantry.sticky-context.core.tab_stops")

-- A fold further than this above the window changes the numbers only when the cursor moves, so
-- that a redraw stays fast in a block of many thousands of lines.
local LINES_COMPARED = 2000

local M = {}

-- Reads what the header of a window depends on. `most_rows` gives the rows the header of a window
-- can take at most.
M.new = function(most_rows)
  local editor = {}

  editor.windows = function()
    return vim.api.nvim_tabpage_list_wins(0)
  end

  editor.rows_between = function(win, from, to)
    return vim.api.nvim_win_call(win, function()
      local rows = 0
      local line = from
      while line < to do
        local fold_end = vim.fn.foldclosedend(line)
        line = (fold_end == -1 and line or fold_end) + 1
        rows = rows + 1
      end
      return rows
    end)
  end

  editor.screen_rows_of = ScreenRows.new({
    win_call = vim.api.nvim_win_call,
    win_get_height = vim.api.nvim_win_get_height,
    win_text_height = vim.api.nvim_win_text_height,
    winsaveview = vim.fn.winsaveview,
  })

  editor.tab_stops_of = function(win)
    local buf = vim.api.nvim_win_get_buf(win)
    local info = vim.fn.getwininfo(win)[1]
    local own = vim.bo[buf].vartabstop
    local widths = own ~= "" and vim.tbl_map(tonumber, vim.split(own, ",")) or { vim.bo[buf].tabstop }
    return tab_stops.behind(widths, info.textoff, info.leftcol)
  end

  local covered = Covered.new({
    windows = editor.windows,
    get_current_win = vim.api.nvim_get_current_win,
    win_get_config = vim.api.nvim_win_get_config,
    win_get_position = vim.api.nvim_win_get_position,
  })
  editor.is_covered = function(win)
    return covered(win, most_rows(win))
  end

  -- Gives a text that differs when the header of `win` has to be drawn again. `first_line` is the
  -- first line that the header pins.
  editor.view_of = function(win, first_line)
    local top = vim.fn.line("w0", win)
    local cursor = vim.api.nvim_win_get_cursor(win)[1]
    local first = math.max(math.min(first_line or top, top), top - LINES_COMPARED)
    local buf = vim.api.nvim_win_get_buf(win)
    local place = vim.api.nvim_win_get_config(win)
    return table.concat({
      editor.rows_between(win, first, math.min(cursor, vim.fn.line("w$", win))),
      editor.screen_rows_of(win)(cursor),
      editor.tab_stops_of(win),
      vim.api.nvim_buf_get_changedtick(buf),
      tostring(place.hide),
      tostring(place.zindex),
      table.concat(vim.fn.win_screenpos(win), ","),
      vim.v.hlsearch,
      tostring(editor.is_covered(win)),
    }, ":")
  end

  return editor
end

return M
