local t = require("test.testutil")
local complete = require("pantry.search.complete")
local eq = t.eq

t.describe("search complete", function()
  t.it("only a search command line gets suggestions", function()
    eq({ true, true }, { complete.wanted("/", 1), complete.wanted("?", 1) })
    eq(
      { false, false, false, false },
      { complete.wanted(":", 1), complete.wanted("=", 1), complete.wanted("@", 1), complete.wanted("", 1) }
    )
  end)

  t.it("a buffer over 5000 lines gets no suggestions", function()
    eq({ true, false }, { complete.wanted("/", 5000), complete.wanted("/", 5001) })
  end)

  t.it("the menu must open with nothing selected, so 'wildmode' is swapped and put back", function()
    eq({ set = { wildmode = "noselect,full" }, restore = { wildmode = "full" } }, complete.swap({ wildmode = "full" }))
    eq(
      { set = { wildmode = "noselect,full" }, restore = { wildmode = "longest:full,full" } },
      complete.swap({ wildmode = "longest:full,full" })
    )
    eq({ set = {}, restore = {} }, complete.swap({ wildmode = "noselect:lastused,full" }))
  end)

  t.it("a cancelled search gets its pattern and highlighting back, a finished one keeps its own", function()
    local saved = complete.save({ wildmode = "full", pattern = "old", hlsearch = 0 })
    eq({ wildmode = "noselect,full" }, saved.set)
    eq({ options = { wildmode = "full" }, pattern = "old", hlsearch = 0 }, complete.undo(saved, true))
    eq({ options = { wildmode = "full" } }, complete.undo(saved, false))
  end)
end)
