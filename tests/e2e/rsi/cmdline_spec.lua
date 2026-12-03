local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local e = Helpers.editing()
local eq = t.eq

t.describe("rsi cmdline", function()
  Helpers.rsi_child()

  t.it("<C-a> moves to the start", function()
    Helpers.type_keys(":abc", "<C-a>")
    eq({ "abc", 1 }, e.cmdline())
  end)

  t.it("<C-b> and <C-f> move one character", function()
    Helpers.type_keys(":abc", "<C-b>", "<C-b>")
    eq({ "abc", 2 }, e.cmdline())
    Helpers.type_keys("<C-f>")
    eq({ "abc", 3 }, e.cmdline())
  end)

  t.it("<C-f> at the end opens the command-line window", function()
    Helpers.type_keys(":abc", "<C-f>")
    eq(":", n.fn.getcmdwintype())
  end)

  t.it("<C-d> deletes the character under the cursor", function()
    Helpers.type_keys(":abc", "<C-a>", "<C-d>")
    eq({ "bc", 1 }, e.cmdline())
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

  t.it("<C-t> swaps the characters around the cursor", function()
    Helpers.type_keys(":abcd", "<C-a>", "<C-f>", "<C-f>", "<C-t>")
    eq({ "acbd", 4 }, e.cmdline())
  end)

  t.it("<C-t> at the end swaps the last two characters", function()
    Helpers.type_keys(":abcd", "<C-t>")
    eq({ "abdc", 5 }, e.cmdline())
  end)

  t.it("<C-k> deletes to the end", function()
    Helpers.type_keys(":abc def", "<C-a>", "<M-f>", "<C-k>")
    eq({ "abc", 4 }, e.cmdline())
  end)

  t.it("<C-u> deletes to the start and leaves registers alone", function()
    n.fn.setreg("-", "keep")
    Helpers.type_keys(":abc def", "<M-b>", "<C-u>")
    eq({ "def", 1 }, e.cmdline())
    eq("keep", n.fn.getreg("-"))
  end)

  t.it("<C-w> deletes back to the previous space", function()
    Helpers.type_keys(":foo bar.baz", "<C-w>")
    eq({ "foo ", 5 }, e.cmdline())
  end)

  t.it("<M-p> deletes back one path segment", function()
    Helpers.type_keys(":e /path/to/file", "<M-p>")
    eq({ "e /path/to/", 12 }, e.cmdline())
    Helpers.type_keys("<M-p>")
    eq({ "e /path/", 9 }, e.cmdline())
  end)

  t.it("<M-b> and <M-f> move by word", function()
    Helpers.type_keys(":foo bar", "<M-b>")
    eq({ "foo bar", 5 }, e.cmdline())
    Helpers.type_keys("<C-a>", "<M-f>")
    eq({ "foo bar", 4 }, e.cmdline())
  end)

  t.it("<M-d> deletes the next word", function()
    Helpers.type_keys(":foo bar", "<C-a>", "<M-d>")
    eq({ " bar", 1 }, e.cmdline())
  end)

  t.it("<M-BS> and <M-C-h> delete the previous word", function()
    Helpers.type_keys(":foo bar.baz", "<M-BS>")
    eq({ "foo bar.", 9 }, e.cmdline())
    Helpers.type_keys("<M-C-h>")
    eq({ "foo ", 5 }, e.cmdline())
  end)

  t.it("<M-u>, <M-l> and <M-c> change the case of the next word", function()
    Helpers.type_keys(":foo BAR baz", "<C-a>", "<M-u>", "<M-l>", "<M-c>")
    eq({ "FOO bar Baz", 12 }, e.cmdline())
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
