local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.builtin_keys")
end

local normal = "2. Normal mode\t\t\t\t\t\t*normal-index*"

t.describe("keytools builtin keys", function()
  t.it("reads a row of the normal-mode table as a mapping record", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({ normal, "|CTRL-A|\tCTRL-A\t\t2  add N to number at/after cursor" })

    t.eq({ { mode = "n", keys = { "<C-a>" }, desc = "add N to number at/after cursor" } }, records)
  end)
end)
