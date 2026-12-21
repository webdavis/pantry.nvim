local t = require("test.testutil")

local functions = require("pantry.helptools.core.functions")

t.describe("helptools functions", function()
  t.it("reads a public function with the note written above it", function()
    local text = "local M = {}\n\n---Open a folder in oil.\nfunction M.open(dir) end\n\nreturn M\n"

    t.eq({ { name = "open", note = "Open a folder in oil." } }, functions(text))
  end)
end)
