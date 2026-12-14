local json_file = require("pantry.packtools.adapters.json_file")

-- vim.pack installs a plugin missing from disk from the address in its lock file, not the list's.
return function()
  local srcs = {}
  for name, data in pairs(json_file(vim.fn.stdpath("config") .. "/nvim-pack-lock.json").plugins or {}) do
    srcs[name] = data.src
  end
  return srcs
end
