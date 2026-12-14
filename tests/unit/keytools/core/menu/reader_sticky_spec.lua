local t = require("test.testutil")
local Reader = require("tests.helpers.keytools_reader")

local actions, make_sut, mapping, own = Reader.actions, Reader.make_sut, Reader.mapping, Reader.own

t.describe("keytools reader with a sticky prefix", function()
  t.it("asks for the sticky prefix again before a choice under it runs", function()
    local reader, log = make_sut(
      { own("n", { "<C-W>", "+" }), mapping("n", { "<C-W>", "m" }) },
      { "+" },
      { sticky = { ["<C-W>"] = true } }
    )

    reader.follow("n", "<C-W>")

    t.eq({ { hide = true }, { again = "<C-W>" }, { pass = "<C-W>+" } }, actions(log))
  end)
end)
