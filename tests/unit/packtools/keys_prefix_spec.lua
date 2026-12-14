local t = require("test.testutil")

local keys = require("pantry.packtools.core.keys")

t.describe("packtools keys given again after a load", function()
  t.it("leaves operator-pending mode and gives the register, count, operator and forced motion again", function()
    t.eq({ "<Esc>", '"a2dV' }, { keys.prefix("noV", 2, "a", "d") })
  end)

  t.it("leaves visual mode and selects the same text again before the register and count", function()
    t.eq({ "<Esc>", 'gv"b4' }, { keys.prefix("\22", 4, "b", "") })
  end)

  t.it("gives the register alone in normal mode when no count was typed", function()
    t.eq({ "", '""' }, { keys.prefix("n", 0, '"', "") })
  end)

  t.it("gives nothing again in insert mode, so the typed text stays as it is", function()
    t.eq({ "", "" }, { keys.prefix("i", 0, '"', "") })
  end)
end)
