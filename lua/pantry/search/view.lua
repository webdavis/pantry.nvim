local cursor_of = require("pantry.search.cursor")
local locate = require("pantry.search.locate")
local source = require("pantry.search.source")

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

M.new = function(prepare)
  local uncounted = { notice = "spans lines, not counted" }

  return function(win, opts)
    local now = state()
    local pattern = source.pattern(now, opts)
    if not pattern or vim.api.nvim_win_get_config(win).relative ~= "" then
      return nil
    end
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].filetype == "pantry-search" then
      return nil
    end
    local typing = source.typing(now)
    local find = prepare(pattern, typing)
    if not find then
      return uncounted
    end
    local found = find(buf)
    local cursor = cursor_of(win)
    local place = locate(found, cursor, typing)
    return place
      and {
        matches = found,
        place = place,
        forward = vim.v.searchforward == 1,
        partial = found.scanned ~= nil or found.skipped == true,
        cursor_row = cursor.row,
        beyond = found.scanned ~= nil and cursor.row >= found.scanned,
      }
  end
end

return M
