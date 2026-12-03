local t = require("test.testutil")
local items = require("pantry.search.list.items")
local buffer = require("tests.helpers.search").buffer
local eq = t.eq

t.describe("search list items", function()
  t.it("one buffer gives one group with its matches and lines", function()
    local buf = buffer({ "x", "foo foo" }, "lib/a.lua")
    eq({
      {
        buf = buf,
        name = "lib/a.lua",
        lines = { "x", "foo foo" },
        matches = { { row = 1, col = 0, end_col = 3 }, { row = 1, col = 4, end_col = 7 } },
      },
    }, items.groups("foo", { buf }))
  end)

  t.it("every listed buffer that has a match gives a group", function()
    local a = buffer({ "foo" }, "a.lua")
    local b = buffer({ "bar" }, "b.lua")
    local c = buffer({ "x", "foo" }, "c.lua")
    local scratch = buffer({ "foo" })
    local candidates = { [a] = true, [b] = true, [c] = true, [scratch] = true }
    local listed = vim.tbl_filter(function(buf)
      return candidates[buf]
    end, items.listed())

    local groups = items.groups("foo", listed)

    eq(
      { { a, "a.lua" }, { c, "c.lua" } },
      vim.tbl_map(function(group)
        return { group.buf, group.name }
      end, groups)
    )
  end)
end)
