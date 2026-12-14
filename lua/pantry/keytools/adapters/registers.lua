local M = {}

-- The clipboard registers are left out: reading them runs an outside program on every menu.
local NAMES = '"0123456789abcdefghijklmnopqrstuvwxyz-.:/%#'

M.list = function()
  local list = {}
  for name in NAMES:gmatch(".") do
    list[#list + 1] = { name = name, text = vim.fn.getreg(name) }
  end
  return list
end

return M
