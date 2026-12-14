local exit = require("pantry.keytools.adapters.exit")
local store = require("pantry.keytools.adapters.store")
local tally = require("pantry.keytools.tally")

local M = {}

local options

local today = function()
  return os.date("%Y-%m-%d")
end

local file = function()
  return options.file or vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "keytools", "usage.json")
end

local uses = tally.new({
  today = today,
  write = function(fresh)
    store.write(file(), fresh, today(), options.days)
  end,
})

M.start = function(usage_options)
  options = usage_options
  exit.watch(uses.save)
end

M.add = uses.add
M.stop = function()
  exit.stop()
  if options then
    uses.save()
  end
end

return M
