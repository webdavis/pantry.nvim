local t = require("test.testutil")
local status = require("pantry.search.status")
local eq = t.eq

t.describe("search status", function()
  t.it("the status is the index and the total, or empty without a search", function()
    local view = { matches = { {}, {}, {} }, place = { current = 2 } }
    eq("2/3", status.text(view))
    eq("", status.text(nil))
  end)

  t.it("publish() fires User PantrySearch only when the status changes", function()
    local fired = 0
    local id = vim.api.nvim_create_autocmd("User", {
      pattern = "PantrySearch",
      callback = function()
        fired = fired + 1
      end,
    })
    t.finally(function()
      vim.api.nvim_del_autocmd(id)
    end)
    status.publish("2/3")
    status.publish("2/3")
    eq(1, fired)
    status.publish("")
    eq(2, fired)
  end)
end)
