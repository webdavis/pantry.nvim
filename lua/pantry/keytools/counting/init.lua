local clock = require("pantry.keytools.adapters.clock")
local exit = require("pantry.keytools.adapters.exit")
local store = require("pantry.keytools.adapters.store")
local usage = require("pantry.keytools.core.usage")

local M = {}

local uses

M.start = function(options)
  uses = usage.tally({
    today = clock.today,
    read = store.read,
    write = store.write,
    state = vim.fn.stdpath("state"),
  }, options)
end

M.watch = function()
  exit.watch(M.save)
end

M.add = function(record)
  uses.add(record)
end

M.of = function(records)
  return uses.of(records)
end

M.listed = function(records)
  return uses.listed(records)
end

M.save = function()
  uses.save()
end

M.stop = function()
  exit.stop()
  if uses then
    uses.save()
  end
end

return M
