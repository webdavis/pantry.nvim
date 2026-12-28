local line_flash = require("pantry.line_flash")

local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.autoreload")

local GROUP = "PantryAutoreloadChange"

-- Above the 4096 that a plugin's highlight has unless it asks for another, and below a clipboard flash.
local PRIORITY = 9999

local target

local current = function()
  return vim.api.nvim_get_hl(0, { name = GROUP, create = false })
end

local is_ours = function()
  return target ~= nil and current().link == target
end

local draws = function(name)
  local look = vim.api.nvim_get_hl(0, { name = name, link = false })
  if vim.o.termguicolors then
    return look.bg ~= nil or look.reverse == true
  end
  return look.ctermbg ~= nil or (look.cterm or {}).reverse == true
end

M.define = function()
  if is_ours() or next(current()) == nil then
    target = draws("DiffChange") and "DiffChange" or "DiffAdd"
    vim.api.nvim_set_hl(0, GROUP, { link = target, default = true, force = true })
  end
end

M.undefine = function()
  if is_ours() then
    vim.api.nvim_set_hl(0, GROUP, {})
  end
  target = nil
end

M.new = function()
  local timers = {}

  local clear_buffer = function(buf)
    for _, timer in ipairs(timers[buf] or {}) do
      if not timer:is_closing() then
        timer:stop()
        timer:close()
      end
    end
    timers[buf] = nil
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
    end
  end

  local show = function(buf, ranges, timeout)
    clear_buffer(buf)
    if target then
      M.define()
    end
    timers[buf] = {}
    for _, range in ipairs(ranges) do
      local first, last = { range[1] - 1, 0 }, { range[2] - 1, 0 }
      local timer =
        line_flash(buf, namespace, GROUP, first, last, { regtype = "V", timeout = timeout, priority = PRIORITY })
      table.insert(timers[buf], timer)
    end
  end

  local clear = function()
    for buf in pairs(timers) do
      clear_buffer(buf)
    end
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
    end
  end

  return { show = show, clear = clear }
end

return M
