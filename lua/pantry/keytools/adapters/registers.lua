local M = {}

-- The clipboard registers are left out: reading them runs an outside program on every menu.
local NAMES, LONGEST = '"0123456789abcdefghijklmnopqrstuvwxyz-.:/%#', 200

M.list = function()
  local list = {}
  for name in NAMES:gmatch(".") do
    list[#list + 1] = { name = name, text = vim.fn.strcharpart(vim.fn.getreg(name), 0, LONGEST) }
  end
  return list
end

return M
