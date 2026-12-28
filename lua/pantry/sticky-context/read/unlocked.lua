local Idle = require("pantry.sticky-context.read.idle")
local unless_locked = require("pantry.unless_locked")

local M = {}

-- Everything that changes a window or a buffer goes through here. While Neovim lets nothing change,
-- the change waits and tries again after a rest.
M.new = function(defer)
  local waiting = {}
  local unlocked = {}

  local drop = function(key)
    local cancel = waiting[key]
    waiting[key] = nil
    if cancel then
      cancel()
    end
  end

  unlocked.clear = function()
    for key in pairs(waiting) do
      drop(key)
    end
  end

  -- Calls `change` with `key` and `detail`. A newer change for the same key replaces one that waits.
  unlocked.run = function(key, change, detail)
    drop(key)
    if not unless_locked(change, key, detail) then
      waiting[key] = Idle.after_rest(defer, function()
        unlocked.run(key, change, detail)
      end)
    end
  end

  return unlocked
end

return M
