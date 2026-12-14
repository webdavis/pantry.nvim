local t = require("test.testutil")

local searcher = require("pantry.packtools.adapters.searcher")

t.describe("packtools searcher", function()
  t.after_each(function()
    searcher.remove()
  end)

  t.it("keeps one wake-up step when it is added twice", function()
    local before = #package.loaders

    searcher.add(function() end)
    searcher.add(function() end)

    t.eq(before + 1, #package.loaders)
  end)
end)
