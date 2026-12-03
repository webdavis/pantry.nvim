local t = require("test.testutil")
local hover = require("pantry.sticky-context.read.hover")

t.describe("sticky-context inferred returns", function()
  t.it("reads the result of a TypeScript arrow function from a variable hover", function()
    local reply =
      { contents = { language = "typescript", value = "const ready: (active: boolean) => Promise<boolean>" } }

    local result = hover.return_type(reply, "typescript")

    t.eq("Promise<boolean>", result)
  end)
end)
