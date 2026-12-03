local t = require("test.testutil")
local eq = t.eq

t.describe("foyer tasks", function()
  t.it("open tasks are listed with their line numbers", function()
    local lines = { "# Tasks", "", "- [x] Done already", "- [ ] Write the docs", "  - [ ] Add a table" }
    eq({
      { line = 4, text = "Write the docs" },
      { line = 5, text = "Add a table" },
    }, require("pantry.foyer.tasks").open(lines, 3))
  end)

  t.it("only the first tasks are listed, up to the count", function()
    local lines = { "- [ ] One", "- [ ] Two", "- [ ] Three" }
    eq({ { line = 1, text = "One" }, { line = 2, text = "Two" } }, require("pantry.foyer.tasks").open(lines, 2))
  end)

  t.it("a project with no task file has no tasks", function()
    eq({}, require("pantry.foyer.tasks").open(nil, 3))
  end)
end)
