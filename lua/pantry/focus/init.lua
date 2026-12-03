local Keys = require("pantry.keys")
local FocusKeys = require("pantry.focus.keys")
local Provider = require("pantry.focus.provider")
local View = require("pantry.focus.view")
local read = require("pantry.focus.read")

local M = {}

local keys = FocusKeys.new(Keys.new(), M)
local view = View.new(read.window)
local provider = Provider.new(view.range)

local off = {}
local on = false
local group = "pantry.focus"

local define_highlights = function()
  vim.api.nvim_set_hl(0, "PantryFocusDim", { link = "Comment", default = true })
end

local announce = function()
  vim.api.nvim_exec_autocmds("User", { pattern = "PantryFocus", modeline = false })
end

local refresh = function(win)
  if view.refresh(win, vim.api.nvim_win_get_buf(win)) then
    vim.api.nvim__redraw({ win = win, valid = false })
    announce()
  end
end

local follow = function()
  local id = vim.api.nvim_create_augroup(group, {})
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "TextChanged", "TextChangedI", "BufWinEnter" }, {
    group = id,
    callback = function()
      refresh(vim.api.nvim_get_current_win())
    end,
  })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = id,
    callback = function(event)
      keys.map(event.buf, off)
    end,
  })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = id,
    callback = define_highlights,
  })
end

M.is_enabled = function()
  return on
end

M.enable = function()
  if on then
    return
  end
  on = true
  provider.attach()
  follow()
  keys.map(vim.api.nvim_get_current_buf(), off)
  vim.api.nvim__redraw({ valid = false })
  announce()
end

M.disable = function()
  if not on then
    return
  end
  on = false
  provider.detach()
  vim.api.nvim_create_augroup(group, {})
  keys.unmap_all()
  view.reset()
  vim.api.nvim__redraw({ valid = false })
  announce()
end

M.toggle = function()
  if on then
    M.disable()
  else
    M.enable()
  end
end

local step = function(delta)
  if on then
    local win = vim.api.nvim_get_current_win()
    view.step(win, vim.api.nvim_win_get_buf(win), delta)
    refresh(win)
  end
end

M.widen = function()
  step(1)
end

M.narrow = function()
  step(-1)
end

M.lit = function(win)
  if not on then
    return nil
  end
  win = win == 0 and vim.api.nvim_get_current_win() or win
  local range = view.range(win, vim.api.nvim_win_get_buf(win))
  return { first = range.first + 1, last = range.last + 1 }
end

M.setup = function(opts)
  local turned_off = Keys.turned_off(opts, "pantry.focus")
  local enabled = (opts or {}).enabled
  vim.validate("pantry.focus.enabled", enabled, "boolean", true)
  off = turned_off
  M.disable()
  define_highlights()
  if enabled then
    M.enable()
  end
end

return M
