local t = require("test.testutil")
local status = require("pantry.search.status")
local eq = t.eq

t.describe("search status", function()
  t.it("the status is the index and the total, or empty without a search", function()
    local view = { matches = { {}, {}, {} }, place = { current = 2 } }
    eq("2/3", status.text(view))
    eq("", status.text(nil))
  end)

  t.it("a count stopped early shows its total as at least, and the index too past the rows it read", function()
    local view = { matches = { {}, {}, {} }, place = { current = 2 }, partial = true }
    eq("2/>3", status.text(view))
    eq(">3/>3", status.text(vim.tbl_extend("force", view, { beyond = true })))
  end)

  t.it("the count names the scope it is limited to, even with no match in it", function()
    local view = { matches = { {}, {}, {}, {}, {} }, place = { current = 2 }, scope = "comments" }
    eq("2/5 comments", status.text(view))
    eq("0/0 comments", status.text({ matches = {}, place = { current = 0 }, scope = "comments" }))
  end)

  t.it("publishes only when the status text changes", function()
    local fired = 0
    local publish = status.new(function()
      fired = fired + 1
    end)

    publish("2/3")
    publish("2/3")
    publish("")

    eq(2, fired)
  end)
end)
