local t = require("test.testutil")
local section = require("pantry.sticky-context.read.section")

t.describe("sticky-context section facts", function()
  t.it("counts the words and the tasks of a Markdown section", function()
    local lines = {
      "## Install",
      "",
      "Run the installer once.",
      "",
      "- [x] get the key",
      "- [ ] open the port",
      "  - [X] read the docs",
    }

    local found = section.of(table.concat(lines, "\n"))

    t.eq({ words = 14, tasks = { done = 2, total = 3 } }, found)
  end)
end)
