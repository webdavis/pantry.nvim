local cursor_of = require("pantry.search.cursor")
local items = require("pantry.search.list.items")
local locate = require("pantry.search.locate")
local quickfix = require("pantry.search.quickfix")
local render = require("pantry.search.list.render")
local window = require("pantry.search.list.window")

local M = {}

M.new = function(prepare)
  local list = {}
  local close = function() end

  local gather = function(opts)
    local pattern = vim.fn.getreg("/")
    if pattern == "" then
      vim.notify("No search pattern yet")
      return nil
    end
    local find = prepare(pattern)
    if not find then
      vim.notify("the pattern spans lines, no list")
      return nil
    end
    local bufs = opts.all_buffers and items.listed() or { vim.api.nvim_get_current_buf() }
    local groups = items.groups(bufs, find)
    if #groups == 0 then
      vim.notify(('No matches for "%s"'):format(pattern))
      return nil
    end
    return groups, render.title(pattern, groups), find
  end

  local current_match = function(win, find)
    local buf = vim.api.nvim_win_get_buf(win)
    local found = find(buf, true)
    local place = locate(found, cursor_of(win))
    return buf, place and found[place.current]
  end

  list.open = function(opts)
    local caller = vim.api.nvim_get_current_win()
    close()
    if vim.api.nvim_win_is_valid(caller) then
      vim.api.nvim_set_current_win(caller)
    end
    local groups, title, find = gather(opts)
    if groups then
      local source = vim.api.nvim_get_current_win()
      local laid = render.rows(groups, opts.all_buffers)
      close = window.open(source, laid, title, render.line_of(laid.places, current_match(source, find))) or close
    end
  end

  list.quickfix = function(opts)
    local groups, title = gather(opts)
    if groups then
      quickfix.fill(title, groups)
    end
  end

  list.close = function()
    close()
  end

  return list
end

return M
