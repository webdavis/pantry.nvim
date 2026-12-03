local t = require("test.testutil")
local limit = require("pantry.search.limit")
local eq = t.eq

t.describe("search limit", function()
  local original
  t.before_each(function()
    original = vim.o.maxsearchcount
    vim.o.maxsearchcount = 999
  end)

  t.after_each(function()
    limit.restore()
    vim.o.maxsearchcount = original
  end)

  t.it("raise() lifts 'maxsearchcount' to a total that is past it", function()
    limit.raise(1200)

    eq(1200, vim.o.maxsearchcount)
  end)

  t.it("raise() leaves 'maxsearchcount' alone for a total it covers or that Neovim cannot count", function()
    limit.raise(10)
    limit.raise(12000)

    eq(999, vim.o.maxsearchcount)
  end)

  t.it("restore() puts back the value from before the first raise()", function()
    limit.raise(1200)
    limit.raise(1500)

    limit.restore()

    eq(999, vim.o.maxsearchcount)
  end)

  t.it("restore() keeps a value that was set after raise()", function()
    limit.raise(1200)
    vim.o.maxsearchcount = 5000

    limit.restore()

    eq(5000, vim.o.maxsearchcount)
  end)

  t.it("restore() keeps a user value that was raised again", function()
    limit.raise(1200)
    vim.o.maxsearchcount = 1500
    limit.raise(2000)

    limit.restore()

    eq(1500, vim.o.maxsearchcount)
  end)
end)
