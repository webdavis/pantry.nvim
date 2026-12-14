local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.ansible.typing")
local count = 0

M.start = function()
  vim.on_key(function(_, typed)
    if typed ~= "" then
      count = count + 1
    end
  end, namespace)
end

M.stop = function()
  vim.on_key(nil, namespace)
end

M.count = function()
  return count
end

return M
