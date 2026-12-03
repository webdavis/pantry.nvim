local locate = require("pantry.search.locate")
local matches = require("pantry.search.matches")
local scope = require("pantry.search.scope")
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

M.found = function(buf, pattern)
  return scope.apply(buf, matches.get(buf, pattern))
end

M.of = function(win, opts)
  local pattern = source.pattern(state(), opts)
  if not pattern or vim.api.nvim_win_get_config(win).relative ~= "" then
    return nil
  end
  local buf = vim.api.nvim_win_get_buf(win)
  if vim.bo[buf].filetype == "pantry-search" then
    return nil
  end
  local found = M.found(buf, pattern)
  local cursor = vim.api.nvim_win_get_cursor(win)
  local place = locate(found, { row = cursor[1] - 1, col = cursor[2] })
  return place and { matches = found, place = place, forward = vim.v.searchforward == 1 }
end

return M
