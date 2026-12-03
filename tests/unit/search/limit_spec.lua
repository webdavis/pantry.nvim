local t = require("test.testutil")
local new_limit = require("pantry.search.limit").new
local eq = t.eq

t.describe("search limit", function()
  local make_sut = function()
    local options = { maxsearchcount = 999 }
    return new_limit(options), options
  end

  t.it("raise() lifts 'maxsearchcount' to a total that is past it", function()
    local limit, options = make_sut()
    limit.raise(1200)

    eq(1200, options.maxsearchcount)
  end)

  t.it("raise() leaves 'maxsearchcount' alone for a total it covers or that Neovim cannot count", function()
    local limit, options = make_sut()
    limit.raise(10)
    limit.raise(12000)

    eq(999, options.maxsearchcount)
  end)

  t.it("restore() puts back the value from before the first raise()", function()
    local limit, options = make_sut()
    limit.raise(1200)
    limit.raise(1500)

    limit.restore()

    eq(999, options.maxsearchcount)
  end)

  t.it("restore() keeps a value that was set after raise()", function()
    local limit, options = make_sut()
    limit.raise(1200)
    options.maxsearchcount = 5000

    limit.restore()

    eq(5000, options.maxsearchcount)
  end)

  t.it("restore() keeps a user value that was raised again", function()
    local limit, options = make_sut()
    limit.raise(1200)
    options.maxsearchcount = 1500
    limit.raise(2000)

    limit.restore()

    eq(1500, options.maxsearchcount)
  end)
end)
