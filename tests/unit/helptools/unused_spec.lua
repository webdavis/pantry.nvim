local t = require("test.testutil")

local unused = require("pantry.helptools.core.unused")

local DATA = {
  commands = { { name = "Oil" }, { name = "OilSsh" } },
  settings = { { path = "columns", default = {} }, { path = "float.padding", default = 2, yours = 4 } },
  functions = { { name = "open" }, { name = "toggle_hidden" } },
}

t.describe("helptools unused", function()
  t.it("lists the commands never run", function()
    t.eq({ "OilSsh" }, unused(DATA, { Oil = 3 }, "").commands)
  end)

  t.it("lists the settings the user leaves at their default", function()
    t.eq({ "columns" }, unused(DATA, {}, "").settings)
  end)

  t.it("lists the functions the user's config never names", function()
    t.eq({ "toggle_hidden" }, unused(DATA, {}, 'vim.keymap.set("n", "-", require("oil").open)').functions)
  end)
end)
