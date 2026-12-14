local t = require("test.testutil")
local key_table = require("pantry.keytools.core.keys.key_table")

local make_sut = function()
  return require("pantry.keytools.core.keys.checks.free")
end

t.describe("keytools free check", function()
  t.it("lists the candidate keys that nothing is mapped under after a prefix", function()
    local free = make_sut()
    local keys = key_table.new({
      { mode = "n", keys = { "<Space>", "a" } },
      { mode = "n", keys = { "<Space>", "b", "c" } },
      { mode = "x", keys = { "<Space>", "d" } },
    })

    local unused = free.keys(keys, "n", { "<Space>" }, { "a", "b", "c", "d" })

    t.eq({ "c", "d" }, unused)
  end)
end)
