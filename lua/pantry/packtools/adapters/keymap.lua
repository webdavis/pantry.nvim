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

M.new = function(runner)
  local keymap = { map = M.map, unmap = M.unmap, pending = M.pending }
  local waiting = {}

  keymap.deferred = function(name, run)
    waiting[name] = run
    return ("<Cmd>lua %s(%q)<CR>"):format(runner, name)
  end

  keymap.run = function(name)
    waiting[name]()
  end

  return keymap
end

return M
