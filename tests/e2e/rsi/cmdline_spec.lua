local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local e = Helpers.editing()
local eq = t.eq

local KEYS = {
  { key = "<C-a>", typed = { ":abc" }, gives = { "abc", 1 } },
  { key = "<C-b>", typed = { ":abc" }, gives = { "abc", 3 } },
  { key = "<C-f>", typed = { ":abc", "<C-b>", "<C-b>" }, gives = { "abc", 3 } },
  { key = "<C-d>", typed = { ":abc", "<C-b>", "<C-b>", "<C-b>" }, gives = { "bc", 1 } },
  { key = "<C-t>", typed = { ":abcd", "<C-b>", "<C-b>" }, gives = { "acbd", 4 } },
  { key = "<C-k>", typed = { ":abc def", "<C-b>", "<C-b>", "<C-b>", "<C-b>" }, gives = { "abc", 4 } },
  { key = "<C-u>", typed = { ":abc def", "<C-b>", "<C-b>", "<C-b>" }, gives = { "def", 1 } },
  { key = "<C-w>", typed = { ":foo bar.baz" }, gives = { "foo ", 5 } },
  { key = "<M-p>", typed = { ":e /path/to/file" }, gives = { "e /path/to/", 12 } },
  { key = "<M-b>", typed = { ":foo bar" }, gives = { "foo bar", 5 } },
  {
    key = "<M-f>",
    typed = { ":foo bar", "<C-b>", "<C-b>", "<C-b>", "<C-b>", "<C-b>", "<C-b>", "<C-b>" },
    gives = { "foo bar", 4 },
  },
  {
    key = "<M-d>",
    typed = { ":foo bar", "<C-b>", "<C-b>", "<C-b>", "<C-b>", "<C-b>", "<C-b>", "<C-b>" },
    gives = { " bar", 1 },
  },
  { key = "<M-BS>", typed = { ":foo bar.baz" }, gives = { "foo bar.", 9 } },
  { key = "<M-C-h>", typed = { ":foo bar.baz" }, gives = { "foo bar.", 9 } },
  { key = "<M-u>", typed = { ":foo", "<C-b>", "<C-b>", "<C-b>" }, gives = { "FOO", 4 } },
  { key = "<M-l>", typed = { ":FOO", "<C-b>", "<C-b>", "<C-b>" }, gives = { "foo", 4 } },
  { key = "<M-c>", typed = { ":foo", "<C-b>", "<C-b>", "<C-b>" }, gives = { "Foo", 4 } },
}

t.describe("rsi cmdline", function()
  Helpers.rsi_child()

  t.it("each key makes its edit", function()
    local made = {}
    local expected = {}

    for _, case in ipairs(KEYS) do
      Helpers.type_keys(unpack(case.typed))
      Helpers.type_keys(case.key)
      made[case.key] = e.cmdline()
      expected[case.key] = case.gives
      Helpers.type_keys("<C-c>")
    end

    eq(expected, made)
  end)

  t.it("<C-f> at the end opens the command-line window", function()
    Helpers.type_keys(":abc", "<C-f>")
    eq(":", n.fn.getcmdwintype())
  end)

  t.it("<C-d> at the end lists completions", function()
    n.exec_lua([[
    vim.api.nvim_create_user_command("Pick", function() end, {
      nargs = 1,
      complete = function()
        _G.completed = true
        return { "one" }
      end,
    })
  ]])
    Helpers.type_keys(":Pick ", "<C-d>")
    eq(true, n.exec_lua("return _G.completed"))
    eq({ "Pick ", 6 }, e.cmdline())
  end)

  t.it("<C-u> leaves registers alone", function()
    n.fn.setreg("-", "keep")
    Helpers.type_keys(":abc def", "<C-u>")
    eq("keep", n.fn.getreg("-"))
  end)

  t.it("<M-.> inserts the last argument of earlier commands", function()
    n.fn.histadd("cmd", "edit foo.txt")
    n.fn.histadd("cmd", "write bar.txt")
    Helpers.type_keys(":e ", "<M-.>")
    eq({ "e bar.txt", 10 }, e.cmdline())
    Helpers.type_keys("<M-.>")
    eq({ "e foo.txt", 10 }, e.cmdline())
  end)
end)
