local json_file = require("pantry.packtools.adapters.json_file")
local lock_path = require("pantry.packtools.adapters.lock_path")

-- vim.pack installs a plugin missing from disk from the address in its lock file, not the list's.
return function()
  local srcs = {}
  for name, data in pairs(json_file(lock_path()).plugins or {}) do
    srcs[name] = data.src
  end
  return srcs
end
