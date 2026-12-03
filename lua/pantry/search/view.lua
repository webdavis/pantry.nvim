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
    local place = locate(found, cursor_of(win), typing)
    return place and { matches = found, place = place, forward = vim.v.searchforward == 1 }
  end
end

return M
