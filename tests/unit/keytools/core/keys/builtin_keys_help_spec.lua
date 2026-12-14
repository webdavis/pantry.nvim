local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.core.keys.builtin_keys")
end

t.describe("keytools builtin keys help", function()
  t.it("keeps the help topic of each of Neovim's own keys", function()
    local builtin_keys = make_sut()

    local records = builtin_keys.read({
      "2.2 Window commands\t\t\t\t\t\t*CTRL-W*",
      "|CTRL-W_+|\tCTRL-W +\t   increase current window height N lines",
    })

    t.eq("CTRL-W_+", records[1].tag)
  end)
end)
