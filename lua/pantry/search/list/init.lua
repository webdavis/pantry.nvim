local items = require("pantry.search.list.items")
local locate = require("pantry.search.locate")
local quickfix = require("pantry.search.quickfix")
local render = require("pantry.search.list.render")
local view = require("pantry.search.view")
local window = require("pantry.search.list.window")

local M = {}

local gather = function(opts)
  local pattern = vim.fn.getreg("/")
  if pattern == "" then
    vim.notify("No search pattern yet")
    return nil
  end
  local bufs = opts.all_buffers and items.listed() or { vim.api.nvim_get_current_buf() }
  local groups = items.groups(pattern, bufs)
  if #groups == 0 then
    vim.notify(('No matches for "%s"'):format(pattern))
    return nil
  end
  return groups, render.title(pattern, groups)
end

local current_match = function(win)
  local buf, cursor = vim.api.nvim_win_get_buf(win), vim.api.nvim_win_get_cursor(win)
  local found = view.found(buf, vim.fn.getreg("/"))
  local place = locate(found, { row = cursor[1] - 1, col = cursor[2] })
  return buf, place and found[place.current]
end

M.open = function(opts)
  local groups, title = gather(opts)
  if groups then
    local source = vim.api.nvim_get_current_win()
    local laid = render.rows(groups, opts.all_buffers)
    window.open(source, laid, title, render.line_of(laid.places, current_match(source)))
  end
end

M.quickfix = function(opts)
  local groups, title = gather(opts)
  if groups then
    quickfix.fill(title, groups)
  end
end

return M
