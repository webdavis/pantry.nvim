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

M.pending = function()
  return vim.fn.mode(1), vim.v.count, vim.v.register, vim.v.operator
end

return M
