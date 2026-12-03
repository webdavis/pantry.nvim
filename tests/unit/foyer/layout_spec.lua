local t = require("test.testutil")
local eq = t.eq

t.describe("foyer layout", function()
  local model = function(overrides)
    return vim.tbl_extend("force", {
      header = { folder = "pantry", path = "~/pantry" },
      changed = {},
      work = { files = 0, added = 0, removed = 0 },
      tasks = {},
      recent = {},
      pins = {},
      actions = {},
    }, overrides or {})
  end

  local draw = function(overrides, options, window)
    options = vim.tbl_extend("force", { width = 40, hint = false }, options or {})
    return require("pantry.foyer.layout").draw(model(overrides), options, window or { width = 40, height = 0 })
  end

  local recent_row = { key = "1", label = "1", path = "/pantry/one.lua", directory = "", name = "one.lua" }

  t.it("the header comes first, and each card after a blank line", function()
    local lines = draw({ recent = { recent_row }, pins = { { key = "r", name = "README.md" } } }).lines
    eq({
      "  pantry   ~/pantry",
      "",
      "╭─ Recent in this project " .. string.rep("─", 13) .. "╮",
      "│  1  one.lua" .. string.rep(" ", 25) .. " │",
      "╰" .. string.rep("─", 38) .. "╯",
      "",
      "  Project files in ~/pantry",
      "   r  README.md",
    }, lines)
  end)

  t.it("the hint is the last line, unless hint is false", function()
    eq({ "  pantry   ~/pantry", "", "  q close" }, draw({}, { hint = true }).lines)
    eq({ "  pantry   ~/pantry" }, draw({}, { hint = false }).lines)
  end)

  t.it("the hint names only the keys the screen has", function()
    local two = { recent_row, vim.tbl_extend("force", recent_row, { key = "2", label = "2" }) }
    local hint = function(overrides)
      local lines = draw(overrides, { hint = true, width = 60 }, { width = 60, height = 0 }).lines
      return lines[#lines]
    end
    eq("  ↵ / 1 open · q close", hint({ recent = { recent_row } }))
    eq(
      "  ↵ / 1–2 open · letters open project files · q close",
      hint({ recent = two, pins = { { key = "r", name = "README.md" } } })
    )
  end)

  t.it("the block is centred across a wider window and down a taller one, with its highlights", function()
    local drawn = draw({}, { width = 30 }, { width = 40, height = 5 })
    eq({ "", "", "       pantry   ~/pantry" }, drawn.lines)
    eq({ line = 2, from = 7, to = 13, group = "PantryFoyerTitle" }, drawn.highlights[1])
  end)

  t.it("the block shrinks to fit a narrow window", function()
    local lines = draw({ recent = { recent_row } }, { width = 74 }, { width = 30, height = 0 }).lines
    eq(30, vim.fn.strdisplaywidth(lines[3]))
  end)

  t.it("a display width of one hides cards and their row targets", function()
    local options = { width = 1, hint = true }

    local drawn = draw({ recent = { recent_row } }, options)

    eq({}, drawn.rows)
    for _, line in ipairs(drawn.lines) do
      eq(true, vim.fn.strdisplaywidth(vim.trim(line)) <= 1)
    end
  end)

  t.it("each row is listed with its line, keycap, bar and inside, and the cursor starts on the first row", function()
    local drawn = draw({ recent = { recent_row, vim.tbl_extend("force", recent_row, { key = "2", label = "2" }) } })
    local first = drawn.rows[1]
    eq({ 4, recent_row, { from = 4, to = 7 }, { from = 3, to = 4 } }, { first.line, first.row, first.key, first.bar })
    eq({ from = 3, to = #drawn.lines[4] - #"│" }, first.interior)
    eq(5, drawn.rows[2].line)
    eq({ 4, 5 }, drawn.cursor)
  end)

  t.it("the cursor sits on the header when there is no row", function()
    eq({ 3, 5 }, draw({}, { width = 30 }, { width = 40, height = 5 }).cursor)
  end)

  t.it("a window of 20 columns draws every card, and returns", function()
    local changed = vim.tbl_extend("force", recent_row, {
      status = "M",
      word = "modified",
      directory = "lua/plugins/",
      name = "pantry.lua",
      added = 40,
      removed = 3,
      age = 120,
    })
    local drawn = draw({
      changed = { changed },
      work = { files = 1, added = 40, removed = 3 },
      tasks = { { key = "2", label = "2", text = "Fix the exit", due = "today", priority = 1 } },
      source = { title = "Tasks", name = "chores", open = 1 },
      recent = { vim.tbl_extend("force", recent_row, { key = "3", label = "3", directory = "lua/plugins/" }) },
    }, { width = 74, hint = true }, { width = 20, height = 0 })
    eq(3, #drawn.rows)
    for _, line in ipairs(drawn.lines) do
      eq({ line, true }, { line, vim.fn.strdisplaywidth(line) <= 20 })
    end
  end)
end)
