local t = require("test.testutil")
local options = require("pantry.foyer.options")

t.describe("foyer options", function()
  t.it("an unknown task field is rejected with its full name", function()
    local supplied = { tasks = { soruce = "TODO.md" } }

    local message = t.pcall_err(options.resolve, supplied)

    t.matches("pantry%.foyer%.tasks%.soruce", message)
  end)

  t.it("j and k, which move between rows, are no pin and no action letter", function()
    local action = { desc = "jump", action = function() end }

    local messages = {
      t.pcall_err(options.resolve, { pins = { j = "justfile" } }),
      t.pcall_err(options.resolve, { actions = { k = action } }),
    }

    t.matches("pantry%.foyer%.pins%.j: expected a file name or false, on one letter other than j, k and q", messages[1])
    t.matches("pantry%.foyer%.actions%.k: expected a table on one letter other than j, k and q", messages[2])
  end)
end)
