local t = require("test.testutil")
local retain = require("tests.helpers.sticky_layers")("core.coverage_reports")

t.describe("sticky-context coverage reports", function()
  t.it("keeps the last full report alongside one measuring far fewer files", function()
    local full = { files = { a = { true }, b = { false }, c = { false } } }
    local partial = { files = { a = { false } } }
    local initial = retain(nil, full)

    local held = retain(initial, partial)

    t.eq(full, held.full)
    t.eq(partial, held.partial)
  end)
end)
