local t = require("test.testutil")
local eq = t.eq

t.describe("foyer cards tasks", function()
  local texts = function(lines)
    return vim.tbl_map(function(line)
      return table.concat(vim.tbl_map(function(segment)
        return segment[1]
      end, line.segments))
    end, lines)
  end

  local draw = function(tasks, source, width)
    local card = require("pantry.foyer.cards.tasks").card({ tasks = tasks, source = source }, {}, width)
    return card and texts(require("pantry.foyer.card").draw(card, width))
  end

  local chores = { title = "Tasks", name = "chores", open = 2 }

  t.it("a task has a box, its due date as a chip and its priority against the right edge", function()
    local tasks = {
      { label = "4", text = "Fix having to press Enter", due = "today", priority = 1 },
      { label = "5", text = "Review the pantry jars", due = "fri", priority = "P3" },
    }
    eq({
      "╭─ Tasks " .. string.rep("─", 27) .. " from chores · 2 open ─╮",
      "│  4  ☐ Fix having to press Enter" .. string.rep(" ", 14) .. " today   P1 │",
      "│  5  ☐ Review the pantry jars" .. string.rep(" ", 17) .. "   fri   P3 │",
      "╰" .. string.rep("─", 58) .. "╯",
    }, draw(tasks, chores, 60))
  end)

  t.it("a source that failed shows one dim line saying what failed", function()
    local failed =
      { title = "Tasks", name = "chores", open = 0, problem = "chores failed with exit code 2: no such project" }
    eq({
      "╭─ Tasks " .. string.rep("─", 36) .. " from chores ─╮",
      "│     chores failed with exit code 2: no such project" .. string.rep(" ", 5) .. " │",
      "╰" .. string.rep("─", 58) .. "╯",
    }, draw({}, failed, 60))
    local card = require("pantry.foyer.cards.tasks").card({ tasks = {}, source = failed }, {}, 60)
    eq("PantryFoyerProblem", card.entries[1].left[1][2])
  end)

  t.it("there is no tasks card before the source answers, or with no open task", function()
    eq(nil, draw({}, nil, 60))
    eq(nil, draw({}, { title = "Tasks", name = "chores", open = 0 }, 60))
  end)
end)
