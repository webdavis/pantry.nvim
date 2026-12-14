local M = {}

local set

M.set = function(key, open)
  M.del()
  vim.keymap.set("n", key, open, { desc = "keytools: all keys" })
  set = key
end

M.del = function()
  if set then
    pcall(vim.keymap.del, "n", set)
  end
  set = nil
end

return M
