local context = require("pantry.clipboard.context")
local copy = require("pantry.clipboard.copy")
local flash = require("pantry.clipboard.flash")
local operator = require("pantry.clipboard.operator")
local registry = require("pantry.clipboard.registry")

local M = {}

local defaults = { keys = {}, flash = true }
local config = defaults

local deps = {
  write = function(text, regtype)
    vim.fn.setreg("+", text, regtype or "")
    vim.fn.setreg('"', { points_to = "+" })
  end,
  notify = function(message, level)
    vim.notify(message, level)
  end,
  flash = function(buf, range)
    flash.show(buf, range, config.flash, vim.hl.range)
  end,
}

local run = function(found)
  copy.run(found, context.read(), deps)
  if vim.fn.mode() ~= "n" then
    vim.cmd("normal! \27")
  end
end

M.copy = function(what)
  run(registry.find(what))
end

local operator_deps = {
  notify = deps.notify,
  flash = function(buf, range)
    flash.show(buf, range, flash.for_operator(config.flash), vim.hl.range)
  end,
}

M.operator = function()
  return operator.start(operator_deps)
end

local installed = {}
local enabled = false

local unmap = function()
  for _, map in ipairs(installed) do
    if vim.fn.maparg(map.lhs, map.mode, false, true).callback == map.callback then
      vim.keymap.del(map.mode, map.lhs)
    end
  end
  installed = {}
end

local validate = function(opts)
  vim.validate("pantry.clipboard", opts, "table")
  vim.validate("pantry.clipboard.keys", opts.keys, "table", true)
  vim.validate("pantry.clipboard.flash", opts.flash, { "boolean", "table" }, true)
  if type(opts.flash) == "table" then
    vim.validate("pantry.clipboard.flash.timeout", opts.flash.timeout, function(timeout)
      return type(timeout) == "number" and timeout >= 0
    end, true, "a nonnegative number")
    vim.validate("pantry.clipboard.flash.operator", opts.flash.operator, "boolean", true)
  end
  for lhs, what in pairs(opts.keys or {}) do
    local path = ("pantry.clipboard.keys[%s]"):format(lhs)
    vim.validate(path, what, { "string", "table" })
    if type(what) == "table" then
      vim.validate(path .. ".text", what.text, "function")
      vim.validate(path .. ".desc", what.desc, "string", true)
      vim.validate(path .. ".mode", what.mode, { "string", "table" }, true)
    end
  end
end

M.setup = function(opts)
  validate(opts or {})
  local next_config = vim.tbl_extend("force", defaults, opts or {})
  local resolved = registry.resolve(next_config.keys)
  unmap()
  config = next_config
  flash.define()
  for lhs, found in pairs(resolved) do
    local callback = function()
      run(found)
    end
    local modes = found.mode or "n"
    for _, mode in ipairs(type(modes) == "table" and modes or { modes }) do
      vim.keymap.set(mode, lhs, callback, { desc = found.desc and "clipboard: " .. found.desc })
      table.insert(installed, { mode = mode, lhs = lhs, callback = callback })
    end
  end
  enabled = true
end

M.disable = function()
  unmap()
  config = defaults
  enabled = false
end

M.is_enabled = function()
  return enabled
end

return M
