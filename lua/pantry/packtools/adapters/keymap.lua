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

local plug_of = function(id)
  return ("<Plug>(packtools-load-%d)"):format(id)
end

M.deferred = function(id, run)
  vim.keymap.set(modes, plug_of(id), run)
  return plug_of(id)
end

M.forget = function(id)
  if vim.fn.maparg(plug_of(id), "n") ~= "" then
    vim.keymap.del(modes, plug_of(id))
  end
end

return M
