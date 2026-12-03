local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local eq = t.eq

local lua = {
  "local function f(x)",
  "  local a = 1",
  "  if x then",
  "    print(a)",
  "  end",
  "  local t = {",
  "    one = 1,",
  "  }",
  "  return x",
  "end",
}

t.describe("jumps siblings", function()
  Helpers.jumps_child()

  t.it("]j goes to the next statement at the same level", function()
    j.open("lua", lua)
    j.at(2)
    eq(3, j.press("]j"))
    eq(6, j.press("]j"))
    eq(9, j.press("]j"))
  end)

  t.it("]j stops at the end of the block", function()
    j.open("lua", lua)
    j.at(9)
    eq(9, j.press("]j"))
  end)

  t.it("[j goes to the previous statement at the same level", function()
    j.open("lua", lua)
    j.at(9)
    eq(6, j.press("[j"))
    eq(3, j.press("[j"))
  end)

  t.it("a count skips statements", function()
    j.open("lua", lua)
    j.at(2)
    eq(6, j.press("2]j"))
  end)

  t.it("<C-o> returns to where ]j started", function()
    j.open("lua", lua)
    j.at(2)
    j.press("]j")
    eq(2, j.press("<C-o>"))
  end)

  t.it("]j walks Python statements", function()
    j.open("python", { "def f(x):", "    a = 1", "    if a:", "        b()", "    return a" })
    j.at(2)
    eq(3, j.press("]j"))
    eq(5, j.press("]j"))
  end)

  local json = {
    "{",
    '  "a": 1,',
    '  "b": {',
    '    "c": 2',
    "  },",
    '  "d": [',
    "    1,",
    '    {"x": 2}',
    "  ]",
    "}",
  }

  t.it("]j moves between JSON keys at one level", function()
    j.open("json", json)
    j.at(2)
    eq(3, j.press("]j"))
    eq(6, j.press("]j"))
    eq(3, j.press("[j"))
  end)

  t.it("]j moves between JSON array elements", function()
    j.open("json", json)
    j.at(7)
    eq(8, j.press("]j"))
  end)

  local yaml = {
    "a:",
    "  b: 1",
    "  c:",
    "    d: 2",
    "list:",
    "  - one",
    "  - two: 2",
    "    three: 3",
    "e: 3",
  }

  t.it("]j moves between YAML keys at one level", function()
    j.open("yaml", yaml)
    j.at(1)
    eq(5, j.press("]j"))
    eq(9, j.press("]j"))
    j.at(2)
    eq(3, j.press("]j"))
  end)

  t.it("]j moves between YAML list items", function()
    j.open("yaml", yaml)
    j.at(6)
    eq(7, j.press("]j"))
    j.at(8)
    eq(7, j.press("[j"))
  end)

  t.it("]j moves between TOML keys and tables", function()
    j.open("toml", { "[server]", 'host = "x"', "port = 1", "", "[db]", 'name = "y"' })
    j.at(2)
    eq(3, j.press("]j"))
    j.at(1)
    eq(5, j.press("]j"))
  end)
end)
