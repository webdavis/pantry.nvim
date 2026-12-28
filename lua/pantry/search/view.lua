local cursor_of = require("pantry.search.cursor")
local locate = require("pantry.search.locate")
local source = require("pantry.search.source")
local work_window = require("pantry.work_window")

local M = {}

local state = function()
  return {
    hlsearch = vim.v.hlsearch,
    last = vim.fn.getreg("/"),
    cmdtype = vim.fn.getcmdtype(),
    cmdline = vim.fn.getcmdline(),
    incsearch = vim.o.incsearch,
  }
end

-- A program draws the text of a terminal, so labels would lie over it and count again on each output.
local in_use_by_program = function(win, buf)
  return vim.bo[buf].buftype == "terminal"
    and (win ~= vim.api.nvim_get_current_win() or vim.api.nvim_get_mode().mode == "t")
end

M.new = function(prepare, label)
  local uncounted = { notice = "spans lines, not counted" }

  return function(win, opts)
    local now = state()
    local pattern = source.pattern(now, opts)
    if not pattern or not work_window.is(win) then
      return nil
    end
    local buf = vim.api.nvim_win_get_buf(win)
    local filetype = vim.bo[buf].filetype
    if filetype == "pantry-search" or vim.tbl_contains(opts.skip, filetype) or in_use_by_program(win, buf) then
      return nil
    end
    local typing = source.typing(now)
    local find = prepare(pattern, typing)
    if not find then
      return uncounted
    end
    local found, lines = find(buf)
    local cursor = cursor_of(win)
    local scope = label(buf)
    local place = locate(found, cursor, typing) or scope and { current = 0, before = 0, upto = 0 }
    return place
      and {
        scope = scope,
        matches = found,
        place = place,
        forward = vim.v.searchforward == 1,
        partial = found.scanned ~= nil or found.skipped == true,
        cursor_row = cursor.row,
        displaced = lines ~= vim.api.nvim_buf_line_count(buf),
        beyond = found.scanned ~= nil and cursor.row >= found.scanned,
      }
  end
end

return M
