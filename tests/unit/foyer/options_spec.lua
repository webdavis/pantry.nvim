local t = require("test.testutil")
local options = require("pantry.foyer.options")

t.describe("foyer options", function()
  t.it("an unknown task field is rejected with its full name", function()
    local supplied = { tasks = { soruce = "TODO.md" } }

    local message = t.pcall_err(options.resolve, supplied)

    t.matches("pantry%.foyer%.tasks%.soruce", message)
  end)
end)
