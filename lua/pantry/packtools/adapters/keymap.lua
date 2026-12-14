local M = {}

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

M.pending = function()
  return vim.fn.mode(1), vim.v.count, vim.v.register, vim.v.operator
end

local modes = { "n", "x", "s", "o", "i", "c", "t" }

M.deferred = function(id, run)
  local plug = ("<Plug>(packtools-load-%d)"):format(id)
  vim.keymap.set(modes, plug, run)
  return plug
end

return M
