local t = require("test.testutil")
local budget = require("pantry.search.budget")
local eq = t.eq

t.describe("search budget", function()
  t.it("a budget is spent once its milliseconds have passed since it started", function()
    local now = 0
    local start = budget.new(function()
      return now
    end, 20)
    local spent = start()

    local fresh = spent()
    now = 20e6
    local at_the_limit = spent()
    now = 20e6 + 1
    local past = spent()

    eq({ false, false, true }, { fresh, at_the_limit, past })
  end)
end)
