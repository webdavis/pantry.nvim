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
  "  return x",
  "end",
}

t.describe("jumps levels", function()
  Helpers.jumps_child()

  t.it("{ goes out to the start of the enclosing block", function()
    j.open("lua", lua)
    j.at(4)
    eq(3, j.press("{"))
    eq(1, j.press("{"))
  end)

  t.it("{ goes to the enclosing Lua do block", function()
    j.open("lua", { "local function f()", "  do", "    print(1)", "  end", "end" })
    j.at(3)

    local row = j.press("{")

    eq(2, row)
  end)

  t.it("a count goes out several levels", function()
    j.open("lua", lua)
    j.at(4)
    eq(1, j.press("2{"))
  end)

  t.it("<C-o> returns to where { started", function()
    j.open("lua", lua)
    j.at(4)
    j.press("{")
    eq(4, j.press("<C-o>"))
  end)

  t.it("} retraces the levels { came out of", function()
    j.open("lua", lua)
    j.at(4)
    j.press("2{")
    eq(3, j.press("}"))
    eq(4, j.press("}"))
  end)

  t.it("} without history goes to the first nested block", function()
    j.open("lua", lua)
    j.at(1)
    eq(3, j.press("}"))
  end)

  t.it("another cursor move forgets the history", function()
    j.open("lua", lua)
    j.at(4)
    j.press("{")
    j.press("k")
    eq(3, j.press("}"))
  end)

  t.it("a new setup forgets the history", function()
    j.open("lua", lua)
    j.at(4)
    j.press("2{")
    n.exec_lua([[require("pantry.jumps").setup()]])
    eq(3, j.press("2}"))
  end)

  t.it("{ follows Python blocks", function()
    j.open("python", { "def f(x):", "    if x:", "        return 1", "    return 2" })
    j.at(3)
    eq(2, j.press("{"))
    eq(1, j.press("{"))
  end)

  t.it("{ follows JSON objects and keys", function()
    j.open("json", { "{", '  "a": 1,', '  "b": {', '    "c": 2', "  }", "}" })
    j.at(4)
    eq(3, j.press("{"))
    eq(1, j.press("{"))
  end)

  t.it("{ follows YAML keys", function()
    j.open("yaml", { "a:", "  b:", "    c: 1", "d: 2" })
    j.at(3)
    eq(2, j.press("{"))
    eq(1, j.press("{"))
  end)

  t.it("{ uses the built-in blocks when nvim-treesitter-context is missing", function()
    n.exec_lua([[
    for _, dir in ipairs(vim.api.nvim_list_runtime_paths()) do
      if dir:find("nvim%-treesitter%-context") then
        vim.opt.runtimepath:remove(dir)
      end
    end
  ]])
    j.open("lua", lua)
    j.at(4)
    eq(3, j.press("{"))
  end)

  t.it("{ keeps the paragraph motion in a buffer without a parser", function()
    j.open("text", { "a", "", "b", "c" })
    j.at(4)
    eq(2, j.press("{"))
  end)

  t.it("visual { keeps the paragraph motion", function()
    j.open("lua", { "local a = 1", "", "local b = 2", "local c = 3" })
    j.at(4)
    eq(2, j.press("V{"))
  end)
end)
