local t = require("test.testutil")
local Reader = require("tests.helpers.keytools_reader")

local actions, make_sut, own = Reader.actions, Reader.make_sut, Reader.own

local SUGGESTIONS = {
  { key = "1", kind = "mapping", desc = "quick", feed = { "1", "z", "=" } },
  { key = "2", kind = "mapping", desc = "quirk", feed = { "2", "z", "=" } },
}

local suggesting = function(mode, keys)
  return mode == "n" and table.concat(keys) == "z=" and SUGGESTIONS or nil
end

t.describe("keytools reader with live values", function()
  t.it("lists the choices a key of Neovim's own offers, and feeds the keys of the one chosen", function()
    local reader, log = make_sut({ own("n", { "z", "=" }), own("n", { "z", "z" }) }, { "=", "2" }, {
      choices = suggesting,
    })

    reader.follow("n", "z", 3, "a")

    t.eq({ show = SUGGESTIONS }, log[3])
    t.eq({ { hide = true }, { pass = "2z=" } }, actions(log))
  end)

  t.it("passes z= on as typed, asking for no choices, when the next key is already waiting", function()
    local asked = 0
    local reader, log = make_sut({ own("n", { "z", "=" }), own("n", { "z", "z" }) }, { "=" }, {
      choices = function(...)
        asked = asked + 1
        return suggesting(...)
      end,
      waiting = function()
        return true
      end,
    })

    reader.follow("n", "z")

    t.eq({ { { hide = true }, { pass = "z=" } }, 0 }, { actions(log), asked })
  end)

  t.it("passes z= on as typed, asking for no choices, while a macro replays", function()
    local reader, log = make_sut({ own("n", { "z", "=" }), own("n", { "z", "z" }) }, { "=" }, {
      choices = suggesting,
      replaying = function()
        return true
      end,
    })

    reader.follow("n", "z")

    t.eq({ { hide = true }, { pass = "z=" } }, actions(log))
  end)

  t.it("closes the list of choices on a key that is not a choice, passing nothing on", function()
    local reader, log = make_sut({ own("n", { "z", "=" }), own("n", { "z", "z" }) }, { "=", "x" }, {
      choices = suggesting,
    })

    reader.follow("n", "z")

    t.eq({ { hide = true } }, actions(log))
  end)

  t.it("lists the choices of keys that the key table does not hold, such as z= in visual mode", function()
    local reader, log = make_sut({}, { "=", "1" }, {
      choices = function(_, keys)
        return table.concat(keys) == "z=" and SUGGESTIONS or nil
      end,
    })

    reader.follow("x", "z")

    t.eq({ { hide = true }, { pass = "1z=" } }, actions(log))
  end)

  t.it("lists the choices under a group of the user's keys too, and switches to the one chosen", function()
    local buffers = { { key = "1", kind = "mapping", desc = "alpha.txt", feed = { "<Cmd>buffer 3<CR>" } } }
    local reader, log = make_sut({ Reader.mapping("n", { "<Space>", "b", "d" }) }, { "b", "1" }, {
      choices = function(_, keys)
        return table.concat(keys) == "<Space>b" and buffers or nil
      end,
    })

    reader.follow("n", "<Space>")

    t.eq({ { hide = true }, { pass = "<Cmd>buffer 3<CR>" } }, actions(log))
  end)
end)
