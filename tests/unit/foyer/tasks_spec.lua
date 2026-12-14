local t = require("test.testutil")
local eq = t.eq

t.describe("foyer tasks", function()
  t.it("open tasks are listed with their line numbers", function()
    local lines = { "# Tasks", "", "- [x] Done already", "- [ ] Write the docs", "  - [ ] Add a table" }
    eq({
      { line = 4, text = "Write the docs" },
      { line = 5, text = "Add a table" },
    }, require("pantry.foyer.tasks").open(lines))
  end)

  t.it("a task may use any Markdown bullet, with or without indent", function()
    local lines = { "* [ ] Star", "+ [ ] Plus", "1. [ ] Number", "  12. [ ] Indented number", "-[ ] Not a bullet" }

    local open = require("pantry.foyer.tasks").open(lines)

    eq(
      { "Star", "Plus", "Number", "Indented number" },
      vim.tbl_map(function(task)
        return task.text
      end, open)
    )
  end)

  t.it("a project with no task file has no tasks", function()
    eq({}, require("pantry.foyer.tasks").open(nil))
  end)
end)
