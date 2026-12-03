local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local f = Helpers.focusing()
local eq = t.eq

local lua = {
  "local function f(x)",
  "  local a = 1",
  "  if x then",
  "    print(a)",
  "  end",
  "  return x",
  "end",
  "local b = 2",
}

local json = {
  "{",
  '  "a": 1,',
  '  "b": {',
  '    "c": 2,',
  '    "d": 3',
  "  }",
  "}",
}

t.describe("focus dim", function()
  Helpers.new_child([[require("pantry.focus").setup()]])

  t.it("setup leaves every line lit until focus is enabled", function()
    f.open("lua", lua)
    f.at(4)
    eq({ 1, 2, 3, 4, 5, 6, 7, 8 }, f.lit())
  end)

  t.it("enable lights the enclosing block and dims the rest", function()
    f.open("lua", lua)
    f.at(4)
    f.call("enable")
    eq({ 3, 4, 5 }, f.lit())
  end)

  t.it("widen lights the next block out and narrow goes back", function()
    f.open("lua", lua)
    f.at(4)
    f.call("enable")
    f.call("widen")
    eq({ 2, 3, 4, 5, 6 }, f.lit())
    f.call("narrow")
    eq({ 3, 4, 5 }, f.lit())
  end)

  t.it("widen ends at the whole buffer", function()
    f.open("lua", lua)
    f.at(4)
    f.call("enable")
    for _ = 1, 5 do
      f.call("widen")
    end
    eq({ 1, 2, 3, 4, 5, 6, 7, 8 }, f.lit())
    f.call("narrow")
    eq({ 1, 2, 3, 4, 5, 6, 7 }, f.lit())
  end)

  t.it("narrow lights one key and value line in JSON", function()
    f.open("json", json)
    f.at(4)
    f.call("enable")
    eq({ 3, 4, 5, 6 }, f.lit())
    f.call("narrow")
    eq({ 4 }, f.lit())
  end)

  t.it("narrow stops at the line under the cursor", function()
    f.open("json", json)
    f.at(4)
    f.call("enable")
    f.call("narrow")
    f.call("narrow")
    eq({ 4 }, f.lit())
  end)

  t.it("the lit range follows the cursor at the same level", function()
    f.open("json", json)
    f.at(4)
    f.call("enable")
    f.call("narrow")
    Helpers.type_keys("j")
    eq({ 5 }, f.lit())
  end)

  t.it("a buffer without a parser lights the paragraph and then everything", function()
    f.open("text", { "a", "b", "", "c", "d" })
    f.at(4)
    f.call("enable")
    eq({ 3, 4, 5 }, f.lit())
    f.call("widen")
    eq({ 1, 2, 3, 4, 5 }, f.lit())
  end)

  t.it("disable lights every line again", function()
    f.open("lua", lua)
    f.at(4)
    f.call("enable")
    f.call("disable")
    eq({ 1, 2, 3, 4, 5, 6, 7, 8 }, f.lit())
  end)

  t.it("toggle turns focus on and off", function()
    f.open("lua", lua)
    f.at(4)
    f.call("toggle")
    eq({ 3, 4, 5 }, f.lit())
    f.call("toggle")
    eq({ 1, 2, 3, 4, 5, 6, 7, 8 }, f.lit())
  end)

  t.it("dimmed lines use PantryFocusDim, which links to Comment", function()
    eq("Comment", n.api.nvim_get_hl(0, { name = "PantryFocusDim" }).link)
  end)
end)
