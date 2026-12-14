local t = require("test.testutil")
local key_table = require("pantry.keytools.core.keys.key_table")
local undescribed = require("pantry.keytools.core.keys.checks.undescribed")
local wait = require("pantry.keytools.core.keys.checks.wait")

local make_sut = function(records)
  return require("pantry.keytools.core.keys.report").new(function()
    return key_table.new(records)
  end, { undescribed, wait })
end

t.describe("keytools report", function()
  t.it("returns the findings of the checks it is given in each mode sorted by check, mode and keys", function()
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

  t.it("leaves out a recorded clash on a key the allow list names", function()
    local report = require("pantry.keytools.core.keys.report")

    local findings = report.all({
      now = key_table.new({}),
      modes = {},
      checks = {},
      sets = {
        { mode = "n", keys = "<Space>x", source = "/p/a.lua:3" },
        { mode = "n", keys = "<Space>x", source = "/p/b.lua:7" },
      },
      allowed = { ["<Space>x"] = true },
    })

    t.eq({}, findings)
  end)
end)
