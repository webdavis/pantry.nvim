local t = require("test.testutil")
local key_table = require("pantry.keytools.key_table")

local make_sut = function(records)
  return require("pantry.keytools.report").new(function()
    return key_table.new(records)
  end)
end

t.describe("keytools report", function()
  t.it("returns the wait and undescribed findings of each mode sorted by check, mode and keys", function()
    local report = make_sut({
      { mode = "x", keys = { "z" } },
      { mode = "n", keys = { "b" } },
      { mode = "n", keys = { "a" }, desc = "A" },
      { mode = "n", keys = { "a", "a" }, desc = "AA" },
      { mode = "o", keys = { "c" } },
    })

    local findings = report({ "x", "n" })

    t.eq({
      { check = "undescribed", mode = "n", keys = "b", message = "b has no description" },
      { check = "undescribed", mode = "x", keys = "z", message = "z has no description" },
      {
        check = "wait",
        mode = "n",
        keys = "a",
        message = "a waits for the next key because longer mappings start with it",
      },
    }, findings)
  end)
end)
