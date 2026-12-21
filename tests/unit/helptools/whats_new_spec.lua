local t = require("test.testutil")

local whats_new = require("pantry.helptools.core.whats_new")

local DATA = {
  commands = { { name = "Oil" }, { name = "OilSsh" } },
  settings = { { path = "columns" }, { path = "float.border" } },
  functions = { { name = "open" }, { name = "toggle_trash" } },
}

local BEFORE = { commands = { "Oil" }, settings = { "columns" }, functions = { "open" } }

t.describe("helptools what's new", function()
  t.it("lists what a plugin offers now that the page built before did not", function()
    local stored = whats_new.rebuilt(whats_new.rebuilt(nil, BEFORE), whats_new.lists(DATA))

    t.eq(
      { commands = { "OilSsh" }, settings = { "float.border" }, functions = { "toggle_trash" } },
      whats_new.new(stored)
    )
  end)

  t.it("lists nothing new before a page has been built twice", function()
    local empty = { commands = {}, settings = {}, functions = {} }

    t.eq({ empty, empty }, { whats_new.new(nil), whats_new.new(whats_new.rebuilt(nil, BEFORE)) })
  end)
end)
