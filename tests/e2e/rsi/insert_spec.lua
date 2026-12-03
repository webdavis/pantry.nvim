local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local e = Helpers.editing()
local eq = t.eq

local KEYS = {
  { key = "<C-a>", line = "    foo bar", from = "A", gives = "    Xfoo bar" },
  { key = "<C-e>", line = "foo bar", from = "0i", gives = "foo barX" },
  { key = "<C-b>", line = "abc", from = "A", gives = "abXc" },
  { key = "<C-f>", line = "abc", from = "0i", gives = "aXbc" },
  { key = "<C-d>", line = "abc", from = "0i", gives = "Xbc" },
  { key = "<C-k>", line = "foo bar", from = "0wi", gives = "foo X" },
  { key = "<C-u>", line = "  foo bar", from = "A", gives = "  X" },
  { key = "<C-w>", line = "foo bar.baz  ", from = "A", gives = "foo X" },
  { key = "<M-p>", line = "see /path/to/file", from = "A", gives = "see /path/to/X" },
  { key = "<M-b>", line = "foo bar", from = "A", gives = "foo Xbar" },
  { key = "<M-f>", line = "foo bar", from = "0i", gives = "fooX bar" },
  { key = "<M-d>", line = "foo bar", from = "0i", gives = "X bar" },
  { key = "<M-BS>", line = "foo bar.baz", from = "A", gives = "foo bar.X" },
  { key = "<M-C-h>", line = "foo bar.baz", from = "A", gives = "foo bar.X" },
  { key = "<M-u>", line = "foo bar", from = "0i", gives = "FOOX bar" },
  { key = "<M-l>", line = "FOO bar", from = "0i", gives = "fooX bar" },
  { key = "<M-c>", line = "foo bar", from = "0i", gives = "FooX bar" },
}

t.describe("rsi insert", function()
  Helpers.rsi_child()

  t.it("each key makes its edit", function()
    local made = {}
    local expected = {}

    for _, case in ipairs(KEYS) do
      e.lines({ case.line })
      Helpers.type_keys(case.from, case.key, "X", "<Esc>")
      made[case.key] = e.line()
      expected[case.key] = case.gives
    end

    eq(expected, made)
  end)

  t.it("<C-b> on a blank first line stays on the line", function()
    e.lines({ "" })
    Helpers.type_keys("i", "<C-b>", "X", "<Esc>")
    eq({ "X" }, e.buffer())
  end)

  t.it("<C-f> at the end of the line keeps its Neovim meaning", function()
    n.api.nvim_set_option_value("indentkeys", "", {})
    e.lines({ "abc" })
    Helpers.type_keys("A", "<C-f>")
    eq("abc\6", e.line())
  end)

  t.it("<C-d> at the end of the line removes one indent level", function()
    e.lines({ "\tabc" })
    Helpers.type_keys("A", "<C-d>")
    eq("abc", e.line())
  end)

  t.it("word keys count multibyte characters as one", function()
    e.lines({ "één twee" })
    Helpers.type_keys("A", "<M-b>", "<M-b>", "<M-d>", "X")
    eq("X twee", e.line())
  end)

  t.it("dot repeats an insert that moved by word", function()
    e.lines({ "", "" })
    Helpers.type_keys("i", "foo", "<M-b>", "bar", "<Esc>", "j", ".")
    eq({ "barfoo", "barfoo" }, e.buffer())
  end)

  t.it("dot repeats an insert that deleted and changed case", function()
    e.lines({ "abc def ghi", "abc def ghi" })
    Helpers.type_keys("0i", "<M-d>", "<M-u>", "<C-a>", "X", "<Esc>", "j0", ".")
    eq({ " XDEF ghi", " XDEF ghi" }, e.buffer())
  end)

  t.it("one undo reverts the whole insert", function()
    e.lines({ "abc def" })
    Helpers.type_keys("A", "<C-a>", "<M-d>", "<C-e>", "<M-BS>", "X", "<Esc>", "u")
    eq({ "abc def" }, e.buffer())
  end)
end)
