local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local e = Helpers.editing()
local eq = t.eq

t.describe("rsi menu", function()
  Helpers.rsi_child()

  t.it("insert <C-e> goes to blink while its menu is open", function()
    e.open_menu()
    e.lines({ "abc", "xyz" })
    Helpers.type_keys("ggi", "<C-e>")
    eq("xabc", e.line())
  end)

  t.it("insert <C-k> goes to blink while its menu is open", function()
    e.open_menu()
    e.lines({ "abc" })
    Helpers.type_keys("0i", "<C-k>", "e:")
    eq("ëabc", e.line())
  end)

  t.it("command-line <C-k> goes to blink while its menu is open", function()
    e.open_menu()
    Helpers.type_keys(":abc", "<C-a>", "<C-k>", "e:")
    eq({ "ëabc", 3 }, e.cmdline())
  end)

  t.it("command-line <C-y> goes to blink while its menu is open", function()
    Helpers.type_keys(":abc", "<C-u>")
    e.open_menu()
    Helpers.type_keys("<C-y>")
    eq({ "\25", 2 }, e.cmdline())
  end)

  t.it("insert <C-e> goes to the built-in popup menu without blink", function()
    e.lines({ "foobar", "foobaz", "x" })
    Helpers.type_keys("G0i", "foo", "<C-n>", "<C-e>")
    eq("foox", e.line())
  end)
end)
