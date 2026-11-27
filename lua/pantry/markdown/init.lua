local keys = require("pantry.keys")

local M = {}

local group = "pantry.markdown"
local mapped = {}
local on = false

local map = function(buf, off)
  local owned = {}
  for _, key in ipairs(require("pantry.markdown.registry")) do
    if not off[vim.keycode(key.lhs)] then
      keys.map(owned, key.modes, key.lhs, key.action, { buffer = buf, desc = "markdown: " .. key.desc })
    end
  end
  mapped[buf] = owned
end

M.is_enabled = function()
  return on
end

M.disable = function()
  vim.api.nvim_create_augroup(group, {})
  for _, owned in pairs(mapped) do
    keys.unmap(owned)
  end
  mapped = {}
  on = false
end

M.setup = function(opts)
  local off = keys.turned_off(opts, "pantry.markdown")
  M.disable()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup(group, {}),
    pattern = "markdown",
    callback = function(event)
      map(event.buf, off)
    end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "markdown" then
      map(buf, off)
    end
  end
  on = true
end

return M
