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
    local text = table.concat(lines, "\n")
    local node = vim.treesitter.get_string_parser(text, "markdown"):parse()[1]:root():named_child(0)

    local found = section.of(node, text)

    t.eq({ words = 14, tasks = { done = 2, total = 3 } }, found)
  end)
end)
