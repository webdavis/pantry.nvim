local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.autoreload")

local group, target = "PantryAutoreloadChange", "DiffChange"

-- Above the 4096 that a plugin's highlight has unless it asks for another, and below a clipboard flash.
local PRIORITY = 9999

local is_ours = false

M.define = function()
  is_ours = next(vim.api.nvim_get_hl(0, { name = group, create = false })) == nil
  vim.api.nvim_set_hl(0, group, { link = target, default = true })
end

M.undefine = function()
  local current = vim.api.nvim_get_hl(0, { name = group })
  if is_ours and current.link == target then
    vim.api.nvim_set_hl(0, group, {})
  end
end

M.new = function(mark_range)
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
    timers[buf] = {}
    for _, range in ipairs(ranges) do
      local first, last = { range[1] - 1, 0 }, { range[2] - 1, 0 }
      local timer = mark_range(
        buf,
        namespace,
        "PantryAutoreloadChange",
        first,
        last,
        { regtype = "V", timeout = timeout, priority = PRIORITY }
      )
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
