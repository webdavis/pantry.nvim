local exit = require("pantry.keytools.adapters.exit")
local store = require("pantry.keytools.adapters.store")
local usage = require("pantry.keytools.core.usage")

local M = {}

local options, uses

local today = function()
  return os.date("%Y-%m-%d")
end

M.start = function(usage_options)
  options = usage_options
  local file = options.file or vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "keytools", "usage.json")
  uses = usage.tally({
    today = today,
    read = function()
      return store.read(file)
    end,
    write = function(fresh)
      return store.write(file, fresh, today(), options.days)
    end,
  })
end

M.watch = function()
  exit.watch(M.save)
end

M.add = function(record)
  uses.add(record)
end

M.of = function(records)
  return uses.of(records, options)
end

M.listed = function(records)
  return uses.listed(records, options)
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
