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

    local lit = f.lit()

    eq({ 1, 2, 3, 4, 5, 6, 7, 8 }, lit)
  end)

  t.it("enable lights the enclosing block and dims the rest", function()
    f.open("lua", lua)
    f.at(4)

    f.call("enable")
    local lit = f.lit()

    eq({ 3, 4, 5 }, lit)
  end)

  t.it("widen lights the next enclosing Lua block", function()
    f.open("lua", lua)
    f.at(4)
    f.call("enable")

    f.call("widen")
    local lit = f.lit()

    eq({ 2, 3, 4, 5, 6 }, lit)
  end)

  t.it("the lit range follows the cursor at the same level", function()
    f.open("json", json)
    f.at(4)
    f.call("enable")
    f.call("narrow")

    Helpers.type_keys("j")
    local lit = f.lit()

    eq({ 5 }, lit)
  end)

  t.it("dims a closed fold with one mark, however many lines it holds", function()
    local lines = {}
    for row = 1, 5000 do
      lines[row] = row == 4998 and "" or "x"
    end
    f.open("text", lines)
    n.command("set foldmethod=manual | 1,4990fold")
    f.at(5000)
    f.call("enable")
    n.command("redraw")
    n.exec_lua([[
      _G.marks = 0
      local set_mark = vim.api.nvim_buf_set_extmark
      vim.api.nvim_buf_set_extmark = function(...)
        _G.marks = _G.marks + 1
        return set_mark(...)
      end
    ]])

    n.command("redraw!")

    eq(1, n.exec_lua("return _G.marks"))
  end)

  t.it("uses paragraphs when a real buffer has no parser", function()
    f.open("text", { "a", "b", "", "c", "d" })
    f.at(4)

    f.call("enable")
    local lit = f.lit()

    eq({ 3, 4, 5 }, lit)
  end)

  t.it("disable lights every line again", function()
    f.open("lua", lua)
    f.at(4)
    f.call("enable")

    f.call("disable")
    local lit = f.lit()

    eq({ 1, 2, 3, 4, 5, 6, 7, 8 }, lit)
  end)

  t.it("toggle turns focus on and off", function()
    f.open("lua", lua)
    f.at(4)

    f.call("toggle")
    local enabled = f.lit()
    f.call("toggle")
    local disabled = f.lit()

    eq({ { 3, 4, 5 }, { 1, 2, 3, 4, 5, 6, 7, 8 } }, { enabled, disabled })
  end)

  t.it("links the PantryFocusDim highlight group to Comment", function()
    local highlight = n.api.nvim_get_hl(0, { name = "PantryFocusDim" })

    eq("Comment", highlight.link)
  end)
end)
