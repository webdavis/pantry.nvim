local keys = require("pantry.packtools.core.keys")

local M = {}

M.arm = function(entries, loader, ports)
  local mapped = {}
  for at, entry in ipairs(entries) do
    for _, key in ipairs(entry.keys or {}) do
      local mapping = keys.mapping(key, {
        load = function()
          loader.load(entry, "key")
        end,
        loaded = function()
          return loader.loaded(entry)
        end,
        deferred = function(run)
          return ports.deferred(at, run)
        end,
        pending = ports.pending,
      })
      ports.map(mapping)
      mapped[#mapped + 1] = mapping
    end
  end
  return function()
    for at, entry in ipairs(entries) do
      if entry.keys then
        ports.forget(at)
      end
    end
    for _, mapping in ipairs(mapped) do
      ports.unmap(mapping)
    end
  end
end

return M
