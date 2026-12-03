local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.autoreload")

M.define = function()
  vim.api.nvim_set_hl(0, "PantryAutoreloadChange", { link = "DiffChange", default = true })
end

M.new = function(mark_range)
  local show = function(buf, ranges, timeout)
    for _, range in ipairs(ranges) do
      local first, last = { range[1] - 1, 0 }, { range[2] - 1, 0 }
      mark_range(buf, namespace, "PantryAutoreloadChange", first, last, { regtype = "V", timeout = timeout })
    end
  end

  local clear = function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
    end
  end

  return { show = show, clear = clear }
end

return M
