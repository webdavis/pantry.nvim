return function(mapping)
  vim.keymap.set(mapping.mode, mapping.lhs, mapping.callback, mapping.opts)
end
