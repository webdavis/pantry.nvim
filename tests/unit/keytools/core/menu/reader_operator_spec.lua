local t = require("test.testutil")
local Reader = require("tests.helpers.keytools_reader")

local actions, make_sut, mapping, own = Reader.actions, Reader.make_sut, Reader.mapping, Reader.own

t.describe("keytools reader after an operator", function()
  t.it("follows an operator with the keys of operator-pending mode, and lists them at once after two keys", function()
    local word, paragraph = own("o", { "i", "w" }), own("o", { "i", "p" })
    local reader, log = make_sut({
      own("n", { "y" }, { arg = "motion" }),
      own("n", { "y", "y" }),
      word,
      paragraph,
    }, { "i", "w" })

    reader.follow("n", "y", 2, "a")

    t.eq({
      { show_after = 300, rows = { { key = "i", kind = "group", count = 2 }, { key = "y", kind = "mapping" } } },
      { cancel = true },
      {
        show = {
          { key = "p", kind = "mapping", object = paragraph },
          { key = "w", kind = "mapping", object = word },
        },
      },
      { hide = true },
      { pass = "yiw", count = 2, register = "a" },
    }, log)
  end)

  t.it("gives each row after an operator and i or a the operator-pending object it names", function()
    local word, block = own("o", { "a", "w" }), mapping("o", { "a", "b" })
    local reader, log = make_sut({
      own("n", { "c" }, { arg = "motion" }),
      mapping("n", { "c", "a", "x" }),
      word,
      block,
    }, { "a", "<Esc>" })

    reader.follow("n", "c")

    t.eq({
      { key = "b", kind = "mapping", object = block },
      { key = "w", kind = "mapping", object = word },
      { key = "x", kind = "mapping" },
    }, log[3].show)
  end)

  t.it("runs an operator-pending mapping after the operator typed before it", function()
    local reader, log = make_sut({
      own("n", { "d" }, { arg = "motion" }),
      own("n", { "d", "d" }),
      mapping("o", { "i", "n" }),
      own("o", { "i", "w" }),
    }, { "i", "n" })

    reader.follow("n", "d", 2, "a")

    t.eq({ { hide = true }, { run = "in", count = 2, register = "a", before = { "d" } } }, actions(log))
  end)

  t.it("shows nothing while a macro is replaying, and resolves the keys the same way", function()
    local reader, log = make_sut({ mapping("n", { "<Space>", "g", "b" }) }, { "g", "b" }, {
      replaying = function()
        return true
      end,
    })

    reader.follow("n", "<Space>")

    t.eq({ { hide = true }, { run = "<Space>gb" } }, log)
  end)

  t.it("passes no count or register outside normal mode, where Neovim has already used them", function()
    local reader, log = make_sut({ own("x", { "i", "w" }) }, { "w" })

    reader.follow("x", "i", 2, "a")

    t.eq({ { hide = true }, { pass = "iw" } }, actions(log))
  end)

  t.it("shows nothing at once when the next key is already waiting, and reads on", function()
    local reader, log = make_sut({ mapping("n", { "<Space>", "a" }) }, { "a" }, {
      waiting = function()
        return true
      end,
    })

    reader.follow("n", "<Space>")

    t.eq({ { hide = true }, { run = "<Space>a" } }, log)
  end)

  t.it("goes back to the keys after an operator on <BS>, and cancels on a second one", function()
    local word = own("o", { "i", "w" })
    local reader, log = make_sut({
      own("n", { "d" }, { arg = "motion" }),
      own("n", { "d", "d" }),
      word,
    }, { "i", "<BS>", "<BS>" })

    reader.follow("n", "d")

    local after_operator = { { key = "d", kind = "mapping" }, { key = "i", kind = "group", count = 1 } }
    t.eq({
      { show_after = 300, rows = after_operator },
      { cancel = true },
      { show = { { key = "w", kind = "mapping", object = word } } },
      { show_after = 300, rows = after_operator },
      { cancel = true },
      { hide = true },
    }, log)
  end)

  t.it("forgets an operator that <BS> takes back", function()
    local reader, log = make_sut({
      own("n", { "g", "u" }, { arg = "motion" }),
      own("n", { "g", "u", "u" }),
      own("n", { "g", "g" }),
      own("o", { "i", "w" }),
    }, { "u", "<BS>", "<Esc>" })

    reader.follow("n", "g")

    local after_g = { { key = "g", kind = "mapping" }, { key = "u", kind = "both", count = 1 } }
    t.eq({ show_after = 300, rows = after_g }, log[4])
  end)

  t.it("types a labelled key through the mapping before it, after the operator", function()
    local reader, log = make_sut({
      own("n", { "d" }, { arg = "motion" }),
      own("n", { "d", "d" }),
      mapping("o", { "i" }),
      own("o", { "i", "b" }, { label = true }),
    }, { "i", "b" })

    reader.follow("n", "d", 2)

    t.eq({ { hide = true }, { run = "i", count = 2, before = { "d" }, after = { "b" } } }, actions(log))
  end)
end)
