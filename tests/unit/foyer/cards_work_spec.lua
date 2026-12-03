local t = require("test.testutil")
local eq = t.eq

t.describe("foyer cards work", function()
  local texts = function(lines)
    return vim.tbl_map(function(line)
      return table.concat(vim.tbl_map(function(segment)
        return segment[1]
      end, line.segments))
    end, lines)
  end

  local draw = function(rows, work, width, options)
    local card = require("pantry.foyer.cards.work").card({ changed = rows, work = work }, options or {}, width)
    return require("pantry.foyer.card").draw(card, width)
  end

  local pantry = {
    label = "1",
    status = "M",
    word = "modified",
    directory = "lua/plugins/",
    name = "pantry.lua",
    added = 40,
    removed = 3,
    age = 120,
  }
  local remove = {
    label = "2",
    status = "M",
    word = "staged",
    directory = "",
    name = ".chezmoiremove",
    added = 6,
    removed = 0,
    age = 3600,
  }

  t.it("a changed file shows its status in words, its path, its lines, a change bar and its age", function()
    eq({
      "╭─ Work in progress ──────────────────── 2 files · +46 −3 ─╮",
      "│  1  ● modified  lua/plugins/pantry.lua +40 −3  ▰▰▰▰▱  2m │",
      "│  2  ✓ staged    .chezmoiremove         +6      ▰▱▱▱▱  1h │",
      "╰──────────────────────────────────────────────────────────╯",
    }, texts(draw({ pantry, remove }, { files = 2, added = 46, removed = 3 }, 60)))
  end)

  local idea =
    { label = "1", status = "??", word = "new", directory = "docs/ideas/", name = "foyer.md", age = 3 * 3600 }

  t.it("an untracked file says so where its lines would be", function()
    eq({
      "╭─ Work in progress " .. string.rep("─", 18) .. " 1 file · +0 −0 ─╮",
      "│  1  ✚ new       docs/ideas/foyer.md    untracked  3h │",
      "╰" .. string.rep("─", 54) .. "╯",
    }, texts(draw({ idea }, { files = 1, added = 0, removed = 0 }, 56)))
    local lines = texts(draw({ pantry, idea }, { files = 2, added = 40, removed = 3 }, 60))
    local tracked, untracked = "+40 −3  ▰▰▰▰▱  2m │", "    untracked  3h │"
    eq({ tracked, untracked }, { lines[2]:sub(-#tracked), lines[3]:sub(-#untracked) })
  end)

  t.it("a narrow card cuts the folder of a path from the left", function()
    eq(
      "│  1  ● modified  …/pantry.lua +40 −3  ▰▰▰▰▱  2m │",
      texts(draw({ pantry }, { files = 1, added = 40, removed = 3 }, 50))[2]
    )
  end)

  local groups = function(line)
    local found = {}
    for _, segment in ipairs(line.segments) do
      if segment[2] and vim.trim(segment[1]) ~= "" then
        found[vim.trim(segment[1])] = segment[2]
      end
    end
    return found
  end

  t.it("the status is coloured for its word, the folder dim and the name strong", function()
    local found = groups(draw({ pantry }, { files = 1, added = 40, removed = 3 }, 60)[2])
    eq({
      "PantryFoyerModified",
      "PantryFoyerModified",
      "PantryFoyerDirectory",
      "PantryFoyerName",
    }, { found["●"], found["modified"], found["lua/plugins/"], found["pantry.lua"] })
    eq({
      "PantryFoyerAdded",
      "PantryFoyerRemoved",
      "PantryFoyerAdded",
      "PantryFoyerTime",
    }, { found["+40"], found["−3"], found["▰▰▰▰▱"], found["2m"] })
  end)

  t.it("there is no work card with nothing changed", function()
    eq(
      nil,
      require("pantry.foyer.cards.work").card({ changed = {}, work = { files = 0, added = 0, removed = 0 } }, {}, 60)
    )
  end)

  t.it("the columns with no count and no age are left out", function()
    local row = { label = "1", status = "M", word = "modified", directory = "lua/", name = "one.lua" }
    eq(
      "│  1  ● modified  lua/one.lua          │",
      texts(draw({ row }, { files = 1, added = 0, removed = 0 }, 40))[2]
    )
    local added = vim.tbl_extend("force", row, { added = 3, removed = 0 })
    eq(
      "│  1  ● modified  lua/one.lua +3  ▰▱▱▱▱ │",
      texts(draw({ added }, { files = 1, added = 3, removed = 0 }, 41))[2]
    )
  end)

  t.it("a file whose lines are unknown shows no counts and no bar, and the summary shows no line total", function()
    local row = { label = "1", status = "M", word = "modified", directory = "lua/", name = "one.lua" }
    eq({
      "╭─ Work in progress " .. string.rep("─", 10) .. " 1 file ─╮",
      "│  1  ● modified  lua/one.lua" .. string.rep(" ", 9) .. " │",
      "╰" .. string.rep("─", 38) .. "╯",
    }, texts(draw({ row }, { files = 1 }, 40)))
  end)

  t.it("a narrow work row drops its right part and its status word to keep a cut file name", function()
    local lines = texts(draw({ pantry }, { files = 1, added = 40, removed = 3 }, 20))
    eq("│  1  ● …antry.lua │", lines[2])
  end)
end)
