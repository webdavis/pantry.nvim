local t = require("test.testutil")
local key_table = require("pantry.keytools.core.keys.key_table")

local make_sut = function()
  return require("pantry.keytools.core.keys.checks.undescribed")
end

t.describe("keytools undescribed check", function()
  t.it("finds mappings with no description or an empty one, with their sources", function()
    local undescribed = make_sut()
    local keys = key_table.new({
      { mode = "n", keys = { "g", "a" }, source = "/p/a.lua" },
      { mode = "n", keys = { "g", "b" }, desc = "" },
      { mode = "n", keys = { "g", "c" }, desc = "Comment" },
    })

    local findings = undescribed.findings(keys, "n")

    t.eq({
      { check = "undescribed", mode = "n", keys = "ga", source = "/p/a.lua", message = "ga has no description" },
      { check = "undescribed", mode = "n", keys = "gb", message = "gb has no description" },
    }, findings)
  end)
end)
