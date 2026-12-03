local keys = require("pantry.keys")
local registry = require("pantry.markdown.registry")
local toggle = require("pantry.markdown.toggle")

local M = {}

local group = "pantry.markdown"
local keymaps = keys.new()
local on = false

local map = function(buf, off, mappings)
  for _, key in ipairs(mappings) do
    if not off[vim.keycode(key.lhs)] then
      keymaps.map(key.modes, key.lhs, key.action, { buffer = buf, desc = "markdown: " .. key.desc })
    end
  end
end

M.is_enabled = function()
  return on
end

M.disable = function()
  vim.api.nvim_create_augroup(group, {})
  keymaps.unmap()
  on = false
end

M.setup = function(opts)
  local off = keys.turned_off(opts, "pantry.markdown")
  M.disable()
  local mappings = registry.new(toggle.new(vim.api))
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup(group, {}),
    pattern = "markdown",
    callback = function(event)
      map(event.buf, off, mappings)
    end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "markdown" then
      map(buf, off, mappings)
    end
  end
  on = true
end

return M
