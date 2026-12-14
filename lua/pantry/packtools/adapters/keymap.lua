local M = {}

local waiting = {}

M.map = function(mapping)
  vim.keymap.set(mapping.mode, mapping.lhs, mapping.callback, mapping.opts)
end

M.unmap = function(mapping)
  for _, mode in ipairs(mapping.mode) do
    if vim.fn.maparg(mapping.lhs, mode, false, true).callback == mapping.callback then
      vim.keymap.del(mode, mapping.lhs)
    end
  end
end

M.deferred = function(name, run)
  waiting[name] = run
  return ("<Cmd>lua require('pantry.packtools.adapters.keymap').run(%q)<CR>"):format(name)
end

M.run = function(name)
  waiting[name]()
end

-- A <Cmd> ends the pending command and a plugin's setup may move to another window, so the operator,
-- the visual selection, the register and the count are given again after the load.
M.pending = function()
  local mode = vim.fn.mode(1)
  local count = vim.v.count > 0 and tostring(vim.v.count) or ""
  local register = '"' .. vim.v.register
  if mode:sub(1, 2) == "no" then
    return "<Esc>", register .. count .. vim.v.operator .. mode:sub(3)
  end
  if mode:match("^[vV\22]") then
    return "<Esc>", "gv" .. register .. count
  end
  if mode:sub(1, 1) == "n" then
    return "", register .. count
  end
  return "", ""
end

return M
