local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.autoreload")

M.define = function()
  vim.api.nvim_set_hl(0, "PantryAutoreloadChange", { link = "DiffChange", default = true })
end

---@param ranges [integer, integer][]
---@param timeout integer milliseconds
M.show = function(buf, ranges, timeout)
  for _, range in ipairs(ranges) do
    local first, last = { range[1] - 1, 0 }, { range[2] - 1, 0 }
    vim.hl.range(buf, namespace, "PantryAutoreloadChange", first, last, { regtype = "V", timeout = timeout })
  end
end

return M
