local t = require("test.testutil")
local key_table = require("pantry.keytools.core.keys.key_table")

local make_sut = function()
  return require("pantry.keytools.core.keys.checks.wait")
end

t.describe("keytools wait check", function()
  t.it("finds a mapping that also starts a longer mapping in its mode, with its source", function()
    local wait = make_sut()
    local keys = key_table.new({
      { mode = "n", keys = { "<Space>", "p" }, source = "/p/a.lua" },
      { mode = "n", keys = { "<Space>", "p", "p" } },
      { mode = "n", keys = { "<Space>", "f" } },
      { mode = "x", keys = { "<Space>", "f", "f" } },
    })

    local findings = wait.findings(keys, "n")

    t.eq({
      {
        check = "wait",
        mode = "n",
        keys = "<Space>p",
        source = "/p/a.lua",
        message = "<Space>p waits for the next key because longer mappings start with it",
      },
    }, findings)
  end)
end)
