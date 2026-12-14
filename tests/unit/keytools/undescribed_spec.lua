local t = require("test.testutil")
local key_table = require("pantry.keytools.key_table")

local make_sut = function()
  return require("pantry.keytools.checks.undescribed")
end

t.describe("keytools undescribed check", function()
  t.it("finds mappings with no description or an empty one", function()
    local undescribed = make_sut()
    local keys = key_table.new({
      { mode = "n", keys = { "g", "a" } },
      { mode = "n", keys = { "g", "b" }, desc = "" },
      { mode = "n", keys = { "g", "c" }, desc = "Comment" },
    })

    local findings = undescribed.findings(keys, "n")

    t.eq({
      { check = "undescribed", mode = "n", keys = "ga", message = "ga has no description" },
      { check = "undescribed", mode = "n", keys = "gb", message = "gb has no description" },
    }, findings)
  end)
end)
