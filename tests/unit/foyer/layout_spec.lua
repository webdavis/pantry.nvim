local t = require("test.testutil")
local layout = require("pantry.foyer.layout")
local eq = t.eq

t.describe("foyer layout", function()
  local make_sut = function(sections, overrides)
    overrides = overrides or {}
    local model = { header = overrides.header or { folder = "pantry", branch = "main" }, sections = sections }
    local options = vim.tbl_extend("force", { width = 40, hint = false }, overrides.options or {})
    local window = overrides.window or { width = options.width + 6, height = 30 }
    local shown = overrides.shown
      or vim.tbl_map(function(section)
        return math.min(#section.rows, section.cap or #section.rows)
      end, sections)
    local plan = { gaps = overrides.gaps or false, shown = shown }
    return layout.draw(model, options, window, plan, overrides.keys or {})
  end

  local texts = function(drawn)
    return vim.tbl_map(function(line)
      return (line:gsub("^   ", ""))
    end, drawn.lines)
  end

  local file = function(path, fields)
    return vim.tbl_extend(
      "force",
      { target = "/work/pantry/" .. path, path = "/work/pantry/" .. path, text = path },
      fields
    )
  end

  t.it("the header names the folder, then the branch", function()
    local drawn = make_sut({})

    eq({ "pantry   main" }, texts(drawn))
  end)

  t.it("outside a repository the header is the folder alone", function()
    local drawn = make_sut({}, { header = { folder = "pantry" } })

    eq({ "pantry" }, texts(drawn))
  end)

  t.it("each section is a title and its rows, one blank line apart, and digits run on", function()
    local sections = {
      { title = "Changed", counted = true, rows = { file("lua/one.lua", { status = "M" }) } },
      { title = "Recent", rows = { file("two.lua", {}) } },
    }

    local drawn = make_sut(sections)

    eq({
      "pantry   main",
      "Changed (1)",
      "1  M  lua/one.lua",
      "",
      "Recent",
      "2  two.lua",
    }, texts(drawn))
  end)

  t.it("gaps add a blank line at the top, under the header and above the footer", function()
    local sections = { { title = "Recent", rows = { file("one.lua", {}) } } }

    local drawn = make_sut(sections, { gaps = true, options = { hint = true } })

    eq({ "", "pantry   main", "", "Recent", "1  one.lua", "", "" }, texts(drawn))
    eq({ line = 7, col = 3, width = 40, text = "q close   Enter open   j/k select" }, drawn.footer)
  end)

  t.it("the lines a change adds and removes sit against the right edge, and a zero is not drawn", function()
    local sections = {
      {
        title = "Changed",
        counted = true,
        rows = {
          file("one.lua", { status = "M", added = 12, removed = 4 }),
          file("two.lua", { status = "A", added = 3, removed = 0 }),
        },
      },
    }

    local drawn = make_sut(sections)

    eq("1  M  one.lua                     +12 −4", texts(drawn)[3])
    eq("2  A  two.lua                         +3", texts(drawn)[4])
  end)

  t.it("a long path drops its line counts first, then its folders from the left", function()
    local long = "lua/pantry/foyer/handlers/reconcile.lua"
    local sections = { { title = "Changed", counted = true, rows = { file(long, { status = "M", added = 1 }) } } }

    eq("1  M  lua/pantry/foyer/handlers/reconcile.lua", texts(make_sut(sections, { options = { width = 46 } }))[3])
    eq("1  M  …/handlers/reconcile.lua", texts(make_sut(sections, { options = { width = 34 } }))[3])
    eq("1  M  …/reconcile.lua", texts(make_sut(sections, { options = { width = 24 } }))[3])
  end)

  t.it("a file name wider than its row keeps its end, counted in display cells", function()
    local sections = { { title = "Recent", rows = { file("日本語のファイル.lua", {}) } } }

    local drawn = make_sut(sections, { options = { width = 14 }, window = { width = 20, height = 30 } })

    eq("1  …ァイル.lua", texts(drawn)[3])
    eq(14, vim.api.nvim_strwidth(texts(drawn)[3]))
  end)

  t.it("a task shows its due date and priority against the right edge", function()
    local sections = {
      {
        title = "Tasks",
        context = "chores",
        rows = { { target = "task 1", text = "Fix the exit", right = "today  P1" } },
      },
    }

    local drawn = make_sut(sections)

    eq({ "Tasks  chores", "1  Fix the exit                today  P1" }, vim.list_slice(texts(drawn), 2))
  end)

  t.it("a row that does nothing is dim, has no key and is not placed", function()
    local sections = {
      {
        title = "Changed",
        counted = true,
        rows = { { path = "/work/pantry/gone.lua", text = "gone.lua", status = "D" } },
      },
    }

    local drawn = make_sut(sections)

    eq("   D  gone.lua", texts(drawn)[3])
    eq({
      { line = 2, from = 6, to = 9, group = "PantryFoyerContext" },
      { line = 2, from = 9, to = 17, group = "PantryFoyerContext" },
    }, vim.list_slice(drawn.highlights, #drawn.highlights - 1))
    eq({}, drawn.rows)
  end)

  t.it("pins and actions show their own letters", function()
    local sections = {
      {
        title = "Project files",
        rows = {
          { target = "pin J", key = "J", path = "/work/pantry/justfile", text = "justfile" },
          { target = "action n", key = "n", text = "new file" },
        },
      },
    }

    local drawn = make_sut(sections)

    eq({ "Project files", "J  justfile", "n  new file" }, vim.list_slice(texts(drawn), 2))
  end)

  t.it("a section shown in part says how much, and ends in a row that tells how many more", function()
    local rows = {}
    for index = 1, 5 do
      table.insert(rows, file(index .. ".lua", { status = "M" }))
    end

    local drawn = make_sut({ { title = "Changed", counted = true, rows = rows } }, { shown = { 2 } })

    eq({ "Changed (2 of 5)", "1  M  1.lua", "2  M  2.lua", "   3 more" }, vim.list_slice(texts(drawn), 2))
  end)

  t.it("a digit kept from an earlier draw stays with its row, and new rows take the digits not yet used", function()
    local sections = { { title = "Recent", rows = { file("one.lua", {}), file("two.lua", {}) } } }

    local drawn = make_sut(sections, { keys = { ["/work/pantry/two.lua"] = "1" } })

    eq({ "2  one.lua", "1  two.lua" }, vim.list_slice(texts(drawn), 3))
    eq({ ["/work/pantry/two.lua"] = "1", ["/work/pantry/one.lua"] = "2" }, drawn.keys)
  end)

  t.it("rows past the tenth digit have no key", function()
    local rows = {}
    for index = 1, 11 do
      table.insert(rows, file(index .. ".lua", {}))
    end

    local drawn = make_sut({ { title = "Recent", rows = rows } })

    eq({ "0  10.lua", "   11.lua" }, vim.list_slice(texts(drawn), 12))
  end)

  t.it("each row that does something is placed with its line, its key and the cells of the column", function()
    local sections = { { title = "Recent", rows = { file("one.lua", {}) } } }

    local drawn = make_sut(sections)

    eq(
      { { line = 3, col = 3, to = 43, key = "1", target = "/work/pantry/one.lua" } },
      vim.tbl_map(function(placed)
        return { line = placed.line, col = placed.col, to = placed.to, key = placed.key, target = placed.row.target }
      end, drawn.rows)
    )
  end)

  t.it("titles and the header are Title, and counts and the branch are context", function()
    local sections = { { title = "Changed", counted = true, rows = { file("one.lua", { status = "M", added = 1 }) } } }

    local drawn = make_sut(sections)

    eq({
      { line = 0, from = 3, to = 9, group = "PantryFoyerTitle" },
      { line = 0, from = 12, to = 16, group = "PantryFoyerContext" },
      { line = 1, from = 3, to = 10, group = "PantryFoyerTitle" },
      { line = 1, from = 10, to = 14, group = "PantryFoyerContext" },
      { line = 2, from = 41, to = 43, group = "PantryFoyerContext" },
    }, drawn.highlights)
  end)

  t.it("a footer cut to the width of a narrow column keeps its start", function()
    local drawn = make_sut({}, { options = { width = 12, hint = true } })

    eq("q close   E…", drawn.footer.text)
  end)

  t.it("the column is as wide as width, and narrower in a narrow window, with a margin on each side", function()
    local sections = { { title = "Recent", rows = { file("one.lua", {}) } } }

    local wide = make_sut(sections, { window = { width = 100, height = 30 } })
    local narrow = make_sut(sections, { window = { width = 30, height = 30 } })

    eq({ 30, 70 }, { wide.rows[1].col, wide.rows[1].to })
    eq({ 3, 27 }, { narrow.rows[1].col, narrow.rows[1].to })
  end)
end)
