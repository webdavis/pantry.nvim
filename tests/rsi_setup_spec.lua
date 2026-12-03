local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local e = Helpers.editing()
local eq = t.eq

t.describe("rsi setup", function()
  Helpers.new_child()

  t.it("setup() with no options maps every key", function()
    n.exec_lua([[require("pantry.rsi").setup()]])
    Helpers.type_keys(":abc", "<C-b>")
    eq({ "abc", 3 }, e.cmdline())
  end)

  t.it("a key set to false keeps Neovim's meaning in both modes", function()
    n.exec_lua([[require("pantry.rsi").setup({ keys = { ["<C-k>"] = false } })]])
    e.lines({ "abc" })
    Helpers.type_keys("0i", "<C-k>", "e:", "<Esc>")
    eq("ëabc", e.line())
    Helpers.type_keys(":abc", "<C-a>", "<C-k>", "e:")
    eq({ "ëabc", 3 }, e.cmdline())
  end)

  t.it("a key set to false leaves the other keys on", function()
    n.exec_lua([[require("pantry.rsi").setup({ keys = { ["<C-k>"] = false } })]])
    Helpers.type_keys(":abc", "<C-b>")
    eq({ "abc", 3 }, e.cmdline())
  end)

  t.it("a later setup removes a key it turns off, and disable() removes the rest", function()
    n.exec_lua([[require("pantry.rsi").setup()]])
    n.exec_lua([[require("pantry.rsi").setup({ keys = { ["<C-b>"] = false } })]])
    eq({ "", true }, { n.fn.maparg("<C-b>", "c"), n.fn.maparg("<C-f>", "c") ~= "" })
    eq(true, n.exec_lua([[return require("pantry.rsi").is_enabled()]]))
    n.exec_lua([[require("pantry.rsi").disable()]])
    eq("", n.fn.maparg("<C-f>", "c"))
    eq(false, n.exec_lua([[return require("pantry.rsi").is_enabled()]]))
  end)

  t.it("disable() leaves a key the user mapped over", function()
    n.exec_lua([[require("pantry.rsi").setup()]])
    n.command("cnoremap <C-a> <Home>")
    n.exec_lua([[require("pantry.rsi").disable()]])
    eq("<Home>", n.fn.maparg("<C-a>", "c"))
  end)

  t.it("setup() names a keys option of the wrong type and maps nothing", function()
    t.matches(
      'pantry%.rsi%.keys%["<C%-b>"%]: expected boolean, got string',
      t.pcall_err(n.exec_lua, [[require("pantry.rsi").setup({ keys = { ["<C-b>"] = "no" } })]])
    )
    t.matches(
      "pantry%.rsi%.keys: expected table, got boolean",
      t.pcall_err(n.exec_lua, [[require("pantry.rsi").setup({ keys = false })]])
    )
    eq("", n.fn.maparg("<C-f>", "c"))
  end)

  t.it("a later setup starts with an empty kill ring", function()
    n.exec_lua([[require("pantry.rsi").setup()]])
    Helpers.type_keys(":old kill", "<C-u>", "<Esc>")
    n.exec_lua([[require("pantry.rsi").setup()]])
    Helpers.type_keys(":x", "<C-y>")
    eq({ "x", 2 }, e.cmdline())
  end)
end)
