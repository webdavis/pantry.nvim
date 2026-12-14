local M = {}

local waiting = {}

M.map = function(mapping)
  vim.keymap.set(mapping.mode, mapping.lhs, mapping.callback, mapping.opts)
end

M.deferred = function(name, run)
  waiting[name] = run
  return ("<Cmd>lua require('pantry.packtools.adapters.keymap').run(%q)<CR>"):format(name)
end

M.run = function(name)
  waiting[name]()
end

-- A <Cmd> ends the pending command, so the count, the register and an operator are given again after it.
M.pending = function()
  local mode = vim.fn.mode(1)
  local count = vim.v.count > 0 and tostring(vim.v.count) or ""
  local register = '"' .. vim.v.register
  if mode:sub(1, 2) == "no" then
    return "<Esc>", register .. count .. vim.v.operator .. mode:sub(3)
  end
  if mode:match("^[nvV\22]") then
    return "", register .. count
  end
  return "", ""
end

return M
