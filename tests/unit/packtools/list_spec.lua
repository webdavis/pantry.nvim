local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.list")
end

local names = function(entries)
  return vim.tbl_map(function(entry)
    return entry.name
  end, entries)
end

t.describe("packtools list", function()
  t.it("gives the entries in list order with every entry's problems", function()
    local list = make_sut()

    local entries, problems = list.check({ "folke/flash.nvim", { src = "a/b.nvim", wake = 1 }, { dir = 7 } })

    t.eq({ "flash.nvim", "b.nvim" }, names(entries))
    t.eq({
      { plugin = "b.nvim", field = "wake", message = "must be true or false" },
      { plugin = 3, field = "dir", message = "must be text" },
    }, problems)
  end)

  t.it("skips a nil in the list and keeps the entries after it", function()
    local list = make_sut()

    local entries, problems = list.check({ "a/one.nvim", nil, "a/three.nvim" })

    t.eq({ { "one.nvim", "three.nvim" }, {} }, { names(entries), problems })
  end)

  t.it("reports an entry under a named key and keeps it after the listed entries", function()
    local list = make_sut()

    local entries, problems = list.check({ "a/one.nvim", flash = "folke/flash.nvim", "a/two.nvim" })

    t.eq({ "one.nvim", "two.nvim", "flash.nvim" }, names(entries))
    t.eq({ { plugin = "flash.nvim", message = "sits under the key flash; list it without a key" } }, problems)
  end)

  t.it("reports a name listed twice and keeps the first entry", function()
    local list = make_sut()

    local entries, problems = list.check({ "a/flash.nvim", "b/other.nvim", { src = "b/flash.nvim", when = "startup" } })

    t.eq({ { "flash.nvim", "other.nvim" }, "late" }, { names(entries), entries[1].when })
    t.eq({ { plugin = "flash.nvim", field = "name", message = "is listed twice; the first entry is kept" } }, problems)
  end)

  t.it("reports a list that is not a table and gives no entries", function()
    local list = make_sut()

    local checked = { list.check("folke/flash.nvim") }

    t.eq({ {}, { { message = "the plugin list must be a table" } } }, checked)
  end)
end)
