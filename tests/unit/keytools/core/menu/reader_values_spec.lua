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
end)
