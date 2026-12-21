local t = require("test.testutil")

local command_owners = require("pantry.helptools.core.command_owners")

local reader = function(records)
  local read = { calls = 0 }
  setmetatable(read, {
    __call = function()
      read.calls = read.calls + 1
      return records
    end,
  })
  return read
end

local RECORDS = {
  { name = "Oil", file = "/pack/oil.nvim/plugin/oil.lua" },
  { name = "Notes", file = "/home/me/.config/nvim/init.lua" },
}

t.describe("helptools command owners", function()
  t.it("says a command belongs to a plugin when a file outside the config made it", function()
    local owned = command_owners(reader(RECORDS), "/home/me/.config/nvim/")

    t.eq({ true, false }, { owned("Oil"), owned("Notes") })
  end)
end)
