local M = {}

local size = 200
local get_mode = vim.api.nvim_get_mode
local namespace = vim.api.nvim_create_namespace("pantry.keytools.typed")
local keys, modes, count = {}, {}, 0

local on_key = function(_, typed)
  if typed ~= "" then
    local at = count % size + 1
    keys[at], modes[at], count = typed, get_mode().mode, count + 1
  end
end

M.start = function()
  keys, modes, count = {}, {}, 0
  vim.on_key(on_key, namespace)
end

M.stop = function()
  vim.on_key(nil, namespace)
end

M.list = function()
  local list = {}
  for index = math.max(count - size, 0), count - 1 do
    local at = index % size + 1
    list[#list + 1] = { key = vim.fn.keytrans(keys[at]), mode = modes[at] }
  end
  return list
end

return M
