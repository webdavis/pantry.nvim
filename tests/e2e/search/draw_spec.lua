local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

t.describe("search draw", function()
  Helpers.new_child([[require("pantry").setup({ search = { scrollbar = false, hints = true, badge = false } })]])

  local show = function(lines)
    n.api.nvim_set_option_value("lines", 16, {})
    n.api.nvim_set_option_value("columns", 40, {})
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
  end

  t.it("a typed search labels every window from its own cursor until :nohlsearch", function()
    show({ "foo one", "two", "foo three foo", "four", "foo five" })
    Helpers.type_keys("/foo<CR>")
    eq("foo one  ↑ 1N", screen.line(1))
    eq("foo three foo  2/4", screen.line(3))
    eq("foo five  ↓ 2n", screen.line(5))
    n.command("split")
    n.api.nvim_win_set_cursor(0, { 5, 0 })
    eq("foo five  4/4", screen.line(5))
    eq("foo five  ↓ 2n", screen.line(13))
    n.command("nohlsearch")
    eq("foo one", screen.line(1))
  end)

  t.it("a search being typed shows its count before Enter, unless preview is off", function()
    show({ "foo one", "two", "foo three foo", "four", "foo five" })
    Helpers.type_keys("/fo")
    eq("foo three foo  2/5", screen.line(3))
    Helpers.type_keys("<Esc>")
    eq("foo three foo", screen.line(3))
    n.exec_lua([[require("pantry.search").setup({ preview = false, scrollbar = false, badge = false })]])
    Helpers.type_keys("/fo")
    eq("foo three foo", screen.line(3))
    Helpers.type_keys("<CR>")
    eq("foo three foo  2/5", screen.line(3))
  end)

  t.it("counts again when insert mode ends, not on each key typed in it", function()
    show({ "foo", "x" })
    Helpers.type_keys("/foo<CR>")
    local status = function()
      return n.exec_lua([[return require("pantry.search").status()]])
    end

    Helpers.type_keys("jA foo")
    local typing = status()
    Helpers.type_keys("<Esc>")
    local left = status()

    eq({ "1/1", "2/2" }, { typing, left })
    eq("x foo  2/2  ↑ 1N", screen.line(2))
  end)

  t.it("typing a new line hides the labels until insert mode ends, for they would sit on the wrong lines", function()
    show({ "x", "foo one", "x", "foo two" })
    Helpers.type_keys("/foo<CR>", "gg")
    eq("foo two  ↓ 2n", screen.line(4))

    Helpers.type_keys("o")
    local typing = { screen.line(3), screen.line(4), screen.line(5) }
    Helpers.type_keys("<Esc>")

    eq({ "foo one", "x", "foo two" }, typing)
    eq({ "foo one  ↓ 1n", "foo two  ↓ 2n" }, { screen.line(3), screen.line(5) })
  end)

  t.it("typing a new line hides the labels of a search limited to a block too", function()
    show({ "local function f()", "  local x = 1", "  foo(x)", "  local y = 2", "  foo(y)", "end" })
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    Helpers.type_keys("/foo<CR>", "gg")
    n.exec_lua([[require("pantry.search").here()]])
    eq("foo(y)  ↓ 2n", screen.line(5))

    Helpers.type_keys("jo")

    eq({ "foo(x)", "local y = 2", "foo(y)" }, { screen.line(4), screen.line(5), screen.line(6) })
  end)

  t.it("typing new lines in insert mode leaves the match numbers where their matches went", function()
    n.exec_lua([[require("pantry.search").setup({ numbers = true })]])
    local lines = {}
    for row = 1, 40 do
      lines[row] = row % 2 == 0 and ("a"):rep(30) .. " fee" or "x"
    end
    show(lines)
    Helpers.type_keys("/fee<CR>", "gg", "L", "o", "<CR>", "<CR>", "<CR>")
    n.command("redraw")

    local errors = n.api.nvim_get_vvar("errmsg")
    local ns = n.api.nvim_get_namespaces()["pantry.search.numbers"]
    local misplaced = vim.tbl_filter(function(mark)
      local line = n.api.nvim_buf_get_lines(0, mark[2], mark[2] + 1, false)[1]
      return line:sub(mark[3] - 2, mark[3]) ~= "fee"
    end, n.api.nvim_buf_get_extmarks(0, ns, 0, -1, {}))

    eq({ "", {} }, { errors, misplaced })
  end)

  t.it("numbers follow the search being typed", function()
    n.exec_lua([[require("pantry.search").setup({ numbers = true })]])
    show({ "fee table", "x" })
    Helpers.type_keys("/fee<CR>")

    Helpers.type_keys("/tab")
    local typed = screen.line(1)
    Helpers.type_keys("<Esc>")

    eq("fee tab‹1›le  1/1", typed)
  end)

  t.it("the count shows at the end of the line only when its screen cells fit", function()
    show({ "界界界界界界 x foo", "界界界界界 foo" })
    n.api.nvim_set_option_value("columns", 20, {})

    Helpers.type_keys("/foo<CR>")
    local wide = screen.line(1)
    Helpers.type_keys("n")
    local fits = screen.line(2)

    eq("界界界界界界 x foo", wide)
    eq("界界界界界 foo  2/2", fits)
  end)

  t.it("replaces the count and hides the labels and scrollbar when a search can span lines", function()
    n.exec_lua([[
      require("pantry.search").setup({ scrollbar = { min_width = 0, min_height = 0 }, badge = true, hints = true, numbers = true })
    ]])
    show({ "start", "foo", "bar", "foo solo" })
    Helpers.type_keys("/foo<CR>")
    n.command("redraw")
    local previous_windows = #n.api.nvim_list_wins()

    Helpers.type_keys([[/foo\nbar\|foo solo<CR>]])
    local badge = screen.line(1):match("spans lines, not counted$")
    local same_line_match = screen.line(4)
    local windows = #n.api.nvim_list_wins()

    eq(2, previous_windows)
    eq("spans lines, not counted", badge)
    eq("foo solo", same_line_match)
    eq(1, windows)
  end)

  t.it("publishes the notice once and restores the count after the next single-line search", function()
    show({ "start", "foo", "bar", "foo solo" })
    Helpers.type_keys("/foo<CR>")
    n.command("redraw")
    n.exec_lua([[
      local search = require("pantry.search")
      _G.search_statuses = {}
      vim.api.nvim_create_autocmd("User", {
        pattern = "PantrySearch",
        callback = function()
          table.insert(_G.search_statuses, search.status())
        end,
      })
    ]])

    Helpers.type_keys([[/foo\nbar\|foo solo<CR>]])
    n.command("redraw")
    n.command("redraw")
    Helpers.type_keys("/foo<CR>")
    n.command("redraw")
    local statuses = n.exec_lua([[return _G.search_statuses]])

    eq({ "spans lines, not counted", "1/2" }, statuses)
  end)

  t.it("keeps native n and N working for a search that spans lines", function()
    show({ "start", "foo", "bar", "gap", "foo", "bar" })
    Helpers.type_keys([[/foo\nbar<CR>]])

    Helpers.type_keys("n")
    local next_match = n.api.nvim_win_get_cursor(0)
    Helpers.type_keys("N")
    local previous_match = n.api.nvim_win_get_cursor(0)

    eq({ 5, 0 }, next_match)
    eq({ 2, 0 }, previous_match)
  end)

  t.it("does not load listed buffers to build a list for a multiline search", function()
    show({ "start", "foo", "bar", "foo solo" })
    local unopened = n.exec_lua([[
      vim.bo.buflisted = false
      local buf = vim.fn.bufadd("unopened.txt")
      vim.bo[buf].buflisted = true
      return buf
    ]])
    Helpers.type_keys([[/foo\nbar\|foo solo<CR>]])

    n.exec_lua([[require("pantry.search").list({ all_buffers = true })]])
    local loaded = n.fn.bufloaded(unopened)
    local windows = #n.api.nvim_list_wins()

    eq(0, loaded)
    eq(1, windows)
  end)

  t.it("leaves the quickfix list untouched for a multiline search", function()
    show({ "start", "foo", "bar", "foo solo" })
    n.fn.setqflist({}, " ", { title = "Existing", items = { { bufnr = n.api.nvim_get_current_buf(), lnum = 1 } } })
    local before = n.fn.getqflist({ title = 0, items = 0 })
    Helpers.type_keys([[/foo\nbar\|foo solo<CR>]])

    n.exec_lua([[require("pantry.search").quickfix()]])
    local after = n.fn.getqflist({ title = 0, items = 0 })

    eq(before, after)
    eq(1, #n.api.nvim_list_wins())
  end)

  t.it("keeps the magic mode of an accepted search after the option changes", function()
    show({ "start", "fooxbar", "foo", "bar" })
    Helpers.type_keys([=[/foo[^\n]bar<CR>]=])

    n.command("set nomagic")
    local status = n.exec_lua([[return require("pantry.search").status()]])

    eq("1/1", status)
  end)

  t.it("scans using the nomagic mode in which a search was accepted", function()
    show({ "start", "fooxbar", "foo", "bar" })
    n.command("set nomagic")
    Helpers.type_keys([=[/foo\[^\n]bar<CR>]=])

    local before = n.exec_lua([[return require("pantry.search").status()]])
    n.command("set magic")
    local after = n.exec_lua([[return require("pantry.search").status()]])

    eq("1/1", before)
    eq("1/1", after)
  end)

  t.it("counts literal collection escapes when cpoptions contains l", function()
    show({ "start", "footbar", [[foo\bar]], "foo\tbar" })
    n.command("set cpoptions+=l")

    Helpers.type_keys([=[/foo[\t]bar<CR>]=])
    local status = n.exec_lua([[return require("pantry.search").status()]])

    eq("1/2", status)
  end)
end)
