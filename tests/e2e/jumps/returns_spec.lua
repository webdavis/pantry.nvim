local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local eq = t.eq

local lua = {
  "local function f(x)",
  "  if x then",
  "    return 1",
  "  end",
  "  local y = 2",
  "  return y",
  "end",
}

t.describe("jumps returns", function()
  Helpers.jumps_child()

  t.it("]r goes to the next return in Lua", function()
    j.open("lua", lua)
    j.at(1)
    eq(3, j.press("]r"))
    eq(6, j.press("]r"))
  end)

  t.it("[r goes to the previous return", function()
    j.open("lua", lua)
    j.at(7)
    eq(6, j.press("[r"))
    eq(3, j.press("[r"))
  end)

  t.it("a count skips returns", function()
    j.open("lua", lua)
    j.at(1)
    eq(6, j.press("2]r"))
  end)

  t.it("<C-o> returns to where ]r started", function()
    j.open("lua", lua)
    j.at(1)
    j.press("]r")
    eq(1, j.press("<C-o>"))
  end)

  t.it("]r finds Python returns", function()
    j.open("python", { "def f(x):", "    if x:", "        return 1", "    return 2" })
    j.at(1)
    eq(3, j.press("]r"))
    eq(4, j.press("]r"))
  end)

  t.it("]r finds a Rust tail expression and skips a body that ends in a statement", function()
    j.open("rust", {
      "fn noop() {",
      "    let x = 1;",
      "}",
      "fn add(a: i32) -> i32 {",
      "    if a > 0 {",
      "        return a;",
      "    }",
      "    a + 1",
      "}",
    })
    j.at(1)
    eq(6, j.press("]r"))
    eq(8, j.press("]r"))
  end)

  t.it("]r finds Swift returns and single expression bodies but skips closures", function()
    j.open("swift", {
      "func area(width: Int) -> Int {",
      "  width * 2",
      "}",
      "func run() {",
      "  let f = { (x: Int) -> Int in x }",
      "  if f(1) > 1 {",
      "    return",
      "  }",
      "}",
    })
    j.at(1)
    eq(2, j.press("]r"))
    eq(7, j.press("]r"))
  end)

  t.it("]r finds Bash returns and a final echo that is not sent to stderr", function()
    j.open("bash", {
      "greet() {",
      '  if [ -z "$1" ]; then',
      "    return 1",
      "  fi",
      '  echo "hi $1"',
      "}",
      "warn() {",
      '  echo "bad" >&2',
      "}",
      "log() {",
      "  printf '%s' \"$1\" > out.txt",
      "}",
    })
    j.at(1)
    eq(3, j.press("]r"))
    eq(5, j.press("]r"))
    eq(11, j.press("]r"))
  end)

  t.it("]r stays put in a buffer without a parser", function()
    j.open("text", { "return 1", "return 2" })
    j.at(1)
    eq(1, j.press("]r"))
  end)
end)
