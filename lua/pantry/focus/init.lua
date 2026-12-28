local Keys = require("pantry.keys")
local FocusKeys = require("pantry.focus.keys")
local Provider = require("pantry.focus.provider")
local View = require("pantry.focus.core.view")
local dims = require("pantry.focus.dims")
local read = require("pantry.focus.read")
local work_window = require("pantry.work_window")

local M = {}

local keys = FocusKeys.new(Keys.new(), M)

local off = {}
local on = false
local autocmds = {}
local dim_name = "PantryFocusDim"
local dim_default = { link = "Comment", default = true }
local owns_dim = false

local dim_highlight = function()
  return vim.api.nvim_get_hl(0, { name = dim_name, create = false })
end

local define_highlights = function()
  local dim = dim_highlight()
  if next(dim) == nil then
    vim.api.nvim_set_hl(0, dim_name, dim_default)
    owns_dim = vim.deep_equal(dim_highlight(), dim_default)
  elseif not vim.deep_equal(dim, dim_default) then
    owns_dim = false
  end
end

local clear_highlight = function()
  if owns_dim and vim.deep_equal(dim_highlight(), dim_default) then
    vim.cmd.highlight({ args = { "default", "link", dim_name, "NONE" }, bang = true })
    vim.cmd.highlight({ args = { "clear", dim_name } })
  end
  owns_dim = false
end

local announce = function()
  vim.api.nvim_exec_autocmds("User", { pattern = "PantryFocus", modeline = false })
end

local moved = {}

-- A redraw draws only the rows that changed, so a window whose lit lines moved during one is drawn again in full.
local redraw_moved = function(win)
  if next(moved) == nil then
    vim.schedule(function()
      local wins = moved
      moved = {}
      if on then
        for _, id in ipairs(vim.tbl_filter(vim.api.nvim_win_is_valid, vim.tbl_keys(wins))) do
          vim.api.nvim__redraw({ win = id, valid = false })
        end
        announce()
      end
    end)
  end
  moved[win] = true
end

local view = View.new(read, redraw_moved)
local provider = Provider.new(view.range)

local refresh = function(win)
  local buf = vim.api.nvim_win_get_buf(win)
  if dims(win, buf) and view.refresh(win, buf) then
    vim.api.nvim__redraw({ win = win, valid = false })
    announce()
  end
end

local follow = function()
  autocmds = {
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "TextChanged", "TextChangedI", "BufWinEnter" }, {
      callback = function()
        refresh(vim.api.nvim_get_current_win())
      end,
    }),
    vim.api.nvim_create_autocmd("WinEnter", {
      callback = function()
        work_window.enter()
        refresh(vim.api.nvim_get_current_win())
      end,
    }),
    vim.api.nvim_create_autocmd("BufEnter", {
      callback = function(event)
        keys.map(event.buf, off)
      end,
    }),
    vim.api.nvim_create_autocmd("ColorScheme", {
      callback = define_highlights,
    }),
  }
end

M.is_enabled = function()
  return on
end

M.enable = function()
  if on then
    return
  end
  on = true
  define_highlights()
  work_window.enter()
  provider.attach()
  follow()
  keys.map(vim.api.nvim_get_current_buf(), off)
  vim.api.nvim__redraw({ valid = false })
  announce()
end

M.disable = function()
  clear_highlight()
  if not on then
    return
  end
  on = false
  provider.detach()
  for _, id in ipairs(autocmds) do
    pcall(vim.api.nvim_del_autocmd, id)
  end
  autocmds = {}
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
    local buf = vim.api.nvim_win_get_buf(win)
    if dims(win, buf) then
      view.step(win, buf, delta)
      refresh(win)
    end
  end
end

M.widen = function()
  step(1)
end

M.narrow = function()
  step(-1)
end

M.lit = function(win)
  win = win == 0 and vim.api.nvim_get_current_win() or win
  local buf = vim.api.nvim_win_get_buf(win)
  if not on or not dims(win, buf) then
    return nil
  end
  local range = view.range(win, buf)
  return { first = range.first + 1, last = range.last + 1 }
end

M.setup = function(opts)
  local turned_off = Keys.turned_off(opts, "pantry.focus")
  local enabled = (opts or {}).enabled
  vim.validate("pantry.focus.enabled", enabled, "boolean", true)
  off = turned_off
  M.disable()
  if enabled then
    M.enable()
  else
    define_highlights()
  end
end

return M
