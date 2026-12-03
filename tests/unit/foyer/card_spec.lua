local t = require("test.testutil")
local eq = t.eq

t.describe("foyer card", function()
  local texts = function(lines)
    return vim.tbl_map(function(line)
      return table.concat(vim.tbl_map(function(segment)
        return segment[1]
      end, line.segments))
    end, lines)
  end

  t.it("a card has its title and summary in the top border and a keycap on each row", function()
    local lines = require("pantry.foyer.card").draw({
      title = "Tasks",
      summary = "2 open",
      entries = { { label = "1", left = { { "Fix" } }, right = { { "P1" } } } },
    }, 30)
    eq({
      "╭─ Tasks ─────────── 2 open ─╮",
      "│  1  Fix                 P1 │",
      "╰────────────────────────────╯",
    }, texts(lines))
  end)

  t.it("a card can have no summary, and a line with no key", function()
    local lines = require("pantry.foyer.card").draw({
      title = "Recent",
      entries = { { left = { { "could not run chores" } } } },
    }, 30)
    eq({
      "╭─ Recent " .. string.rep("─", 19) .. "╮",
      "│     could not run chores   │",
      "╰────────────────────────────╯",
    }, texts(lines))
  end)

  t.it(
    "the borders, title and summary of a card are highlighted, and the bar and the keycap of a row are marked",
    function()
      local lines = require("pantry.foyer.card").draw({
        title = "Tasks",
        summary = "2 open",
        entries = { { label = "1", left = { { "Fix" } }, row = "first" } },
      }, 30)
      local top = vim.tbl_map(function(segment)
        return segment[2]
      end, lines[1].segments)
      eq(
        { "PantryFoyerBorder", "PantryFoyerTitle", "PantryFoyerBorder", "PantryFoyerSummary", "PantryFoyerBorder" },
        top
      )
      eq({ " ", mark = "bar" }, lines[2].segments[2])
      eq({ " 1 ", "PantryFoyerKey", mark = "key" }, lines[2].segments[3])
      eq("first", lines[2].row)
    end
  )

  t.it("the room for the text of a row keeps one cell before its right part", function()
    local card = require("pantry.foyer.card")
    local room = card.room(30, { { "P1" } })
    eq(19, room)
    local lines = card.draw(
      { title = "Tasks", entries = { { label = "1", left = { { string.rep("x", room) } }, right = { { "P1" } } } } },
      30
    )
    eq("│  1  " .. string.rep("x", 19) .. " P1 │", texts(lines)[2])
  end)

  t.it("a row with no right part fills its room up to the one blank cell every row ends with", function()
    local card = require("pantry.foyer.card")
    local room = card.room(30, {})
    eq(22, room)
    local lines = card.draw({ title = "Tasks", entries = { { left = { { string.rep("x", room) } } } } }, 30)
    eq("│     " .. string.rep("x", 22) .. " │", texts(lines)[2])
  end)

  t.it(
    "a narrow card drops its summary, cuts its title, and drops a row's right part before cutting its text",
    function()
      local lines = require("pantry.foyer.card").draw({
        title = "Recent in this project",
        summary = "from chores · 2 open",
        entries = { { label = "1", left = { { "a long task text" } }, right = { { "today" } } } },
      }, 16)
      eq(
        { "╭─ Recent in … ╮", "│  1  a long … │", "╰" .. string.rep("─", 14) .. "╯" },
        texts(lines)
      )
    end
  )
end)
