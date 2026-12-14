local t = require("test.testutil")
local key_table = require("pantry.keytools.core.keys.key_table")

local make_sut = function()
  return require("pantry.keytools.core.keys.checks.replaced")
end

t.describe("keytools replaced check", function()
  t.it("finds keys in both tables whose mapping or source changed, with the new source", function()
    local replaced = make_sut()
    local earlier = key_table.new({
      { mode = "n", keys = { "g", "a" }, id = "a.lua:1", source = "a.lua" },
      { mode = "n", keys = { "g", "b" }, id = ":B<CR>", source = "b.lua" },
      { mode = "n", keys = { "g", "c" }, id = ":C<CR>", source = "c.lua" },
    })
    local later = key_table.new({
      { mode = "n", keys = { "g", "a" }, id = "z.lua:9", source = "z.lua" },
      { mode = "n", keys = { "g", "b" }, id = ":B<CR>", source = "y.lua" },
      { mode = "n", keys = { "g", "c" }, id = ":C<CR>", source = "c.lua" },
      { mode = "n", keys = { "g", "d" }, id = ":D<CR>", source = "d.lua" },
    })

    local findings = replaced.findings(earlier, later, "n")

    t.eq({
      {
        check = "replaced",
        mode = "n",
        keys = "ga",
        source = "z.lua",
        message = "ga was a.lua:1 from a.lua, now z.lua:9 from z.lua",
      },
      {
        check = "replaced",
        mode = "n",
        keys = "gb",
        source = "y.lua",
        message = "gb was :B<CR> from b.lua, now :B<CR> from y.lua",
      },
    }, findings)
  end)
end)
