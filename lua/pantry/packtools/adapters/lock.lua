-- vim.pack installs a plugin missing from disk from the address in its lock file, not the list's.
return function()
  local ok, text = pcall(vim.fn.readfile, vim.fn.stdpath("config") .. "/nvim-pack-lock.json")
  local okj, lock = pcall(vim.json.decode, ok and table.concat(text, "\n") or "")
  local srcs = {}
  for name, data in pairs(okj and type(lock) == "table" and lock.plugins or {}) do
    srcs[name] = data.src
  end
  return srcs
end
