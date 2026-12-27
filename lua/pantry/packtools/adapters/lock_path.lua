-- Neovim 0.12 has no 'packlockfile' and keeps the lock file in the config folder.
return function()
  if vim.fn.exists("+packlockfile") == 1 then
    return vim.go.packlockfile
  end
  return vim.fn.stdpath("config") .. "/nvim-pack-lock.json"
end
