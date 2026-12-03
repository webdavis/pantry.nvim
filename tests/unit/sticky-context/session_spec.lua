local t = require("test.testutil")

local session = function()
  return require("tests.helpers.sticky_layers")("core.session")
end

t.describe("sticky-context session facts", function()
  t.it("counts breakpoint signs on the function's first and last lines but not outside", function()
    local block = { line = 4, last = 9 }
    local signs = { { lnum = 3 }, { lnum = 4 }, { lnum = 9 }, { lnum = 10 } }

    local count = session().breakpoints(signs, block)

    t.eq(2, count)
  end)
end)
