local keys = require("pantry.focus.keys")
local provider = require("pantry.focus.provider")
local view = require("pantry.focus.view")

local M = {}

local off = {}
local on = false
local group = "pantry.focus"

local define_highlights = function()
  vim.api.nvim_set_hl(0, "PantryFocusDim", { link = "Comment", default = true })
end

local follow = function()
  local id = vim.api.nvim_create_augroup(group, {})
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "TextChanged", "TextChangedI", "BufWinEnter" }, {
    group = id,
    callback = function()
      view.refresh(vim.api.nvim_get_current_win())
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
end

M.toggle = function()
  if on then
    M.disable()
  else
    M.enable()
  end
end

M.widen = function()
  if on then
    view.step(vim.api.nvim_get_current_win(), 1)
  end
end

M.narrow = function()
  if on then
    view.step(vim.api.nvim_get_current_win(), -1)
  end
end

M.setup = function(opts)
  local turned_off = require("pantry.keys").turned_off(opts, "pantry.focus")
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
