local M = {}

local get_mode = vim.api.nvim_get_mode
local namespace = vim.api.nvim_create_namespace("pantry.keytools.typed")
local keys, modes = {}, {}

local on_key = function(_, typed)
  if typed ~= "" then
    keys[#keys + 1] = typed
    modes[#keys] = get_mode().mode
  end
end

M.start = function()
  keys, modes = {}, {}
  vim.on_key(on_key, namespace)
end

M.stop = function()
  vim.on_key(nil, namespace)
end

M.list = function()
  local list = {}
  for at, key in ipairs(keys) do
    list[at] = { key = vim.fn.keytrans(key), mode = modes[at] }
  end
  return list
end

return M
