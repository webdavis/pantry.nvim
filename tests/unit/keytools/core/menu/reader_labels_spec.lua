local t = require("test.testutil")
local Reader = require("tests.helpers.keytools_reader")

local make_sut, mapping, own = Reader.make_sut, Reader.mapping, Reader.own

t.describe("keytools reader labels", function()
  t.it("gives a labelled object after an operator the mapping it is typed through", function()
    local inside, block = mapping("o", { "i" }), own("o", { "i", "b" }, { label = true })
    local reader, log = make_sut({
      own("n", { "d" }, { arg = "motion" }),
      own("n", { "d", "d" }),
      inside,
      block,
    }, { "i", "<Esc>" })

    reader.follow("n", "d")

    local typed = vim.tbl_extend("force", block, { through = inside })
    t.eq({ { key = "b", kind = "mapping", object = typed } }, log[3].show)
  end)
end)
