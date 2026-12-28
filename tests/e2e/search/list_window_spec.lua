local t = require("test.testutil")
local Helpers = require("tests.helpers")
local Screen = require("test.functional.ui.screen")
local n = Helpers.n
local eq = t.eq

t.describe("search list window", function()
  Helpers.new_child([[require("pantry.search").setup({ scrollbar = false })]])

  local source

  local searched = function(lines, pattern)
    n.api.nvim_set_option_value("lines", 24, {})
    n.api.nvim_set_option_value("columns", 60, {})
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    n.fn.setreg("/", pattern)
    n.command("let v:hlsearch = 1")
    source = n.api.nvim_get_current_win()
  end

  local list = function(opts)
    n.exec_lua([[require("pantry.search").list(...)]], opts)
  end

  local rows = function()
    return n.api.nvim_buf_get_lines(0, 0, -1, false)
  end

  t.it("a second list() lists the window it is called from", function()
    searched({ "foo in a" }, "foo")
    n.command("vnew")
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "x", "foo in b" })
    n.command("wincmd l")
    list()
    n.command("wincmd t")

    list()

    eq({ "2:1  foo in b" }, rows())
  end)

  t.it("list() opens a titled bottom split with a row per match, on the current match", function()
    searched({ "local foo = 1", "x", "  foo()", "foo" }, "foo")
    n.api.nvim_win_set_cursor(0, { 3, 2 })
    list()
    eq({ "1:7  local foo = 1", "3:3  foo()", "4:1  foo" }, rows())
    eq(true, n.api.nvim_get_option_value("winbar", { win = 0 }):find('matches for "foo" (3)', 1, true) ~= nil)
    eq(2, n.api.nvim_win_get_cursor(0)[1])
    eq({ 2, 2, 4 }, { n.fn.winnr(), n.fn.winnr("$"), n.api.nvim_win_get_height(0) })
    eq(false, n.api.nvim_get_option_value("modifiable", { buf = 0 }))
  end)

  t.it("the list colours the lines and columns and the matched parts", function()
    searched({ "local foo = 1", "x", "  foo()" }, "foo")
    list()
    local marks = n.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })
    eq(
      {
        { 0, 0, 3, "PantrySearchListLine" },
        { 0, 11, 14, "PantrySearchListMatch" },
        { 1, 0, 3, "PantrySearchListLine" },
        { 1, 5, 8, "PantrySearchListMatch" },
      },
      vim.tbl_map(function(mark)
        return { mark[2], mark[3], mark[4].end_col, mark[4].hl_group }
      end, marks)
    )
  end)

  t.it("moving in the list shows each match in the source window without leaving the list", function()
    local lines = {}
    for row = 1, 60 do
      lines[row] = row % 20 == 0 and "  foo" or "x"
    end
    searched(lines, "foo")
    list()
    local listing = n.api.nvim_get_current_win()
    Helpers.type_keys("j")
    eq({ 40, 2 }, n.api.nvim_win_get_cursor(source))
    Helpers.type_keys("j")
    eq({ 60, 2 }, n.api.nvim_win_get_cursor(source))
    eq(true, n.fn.line("w0", source) > 40)
    eq(listing, n.api.nvim_get_current_win())
  end)

  t.it("Enter jumps to the match and closes the list", function()
    searched({ "foo", "x", "  foo" }, "foo")
    list()
    Helpers.type_keys("j", "<CR>")
    eq(1, #n.api.nvim_list_wins())
    eq(source, n.api.nvim_get_current_win())
    eq({ 3, 2 }, n.api.nvim_win_get_cursor(0))
    Helpers.type_keys("<C-o>")
    eq({ 1, 0 }, n.api.nvim_win_get_cursor(0))
  end)

  t.it("q closes the list and puts the source view back", function()
    local lines = {}
    for row = 1, 60 do
      lines[row] = row % 20 == 0 and "  foo" or "x"
    end
    searched(lines, "foo")
    n.api.nvim_win_set_cursor(0, { 5, 0 })
    list()
    Helpers.type_keys("j", "j", "q")
    eq(1, #n.api.nvim_list_wins())
    eq(source, n.api.nvim_get_current_win())
    eq({ { 5, 0 }, 1 }, { n.api.nvim_win_get_cursor(0), n.fn.line("w0") })
  end)

  t.it("all_buffers lists every listed buffer under its name and previews across buffers", function()
    local folder = n.fn.tempname()
    n.fn.mkdir(folder, "p")
    n.fn.writefile({ "foo a" }, folder .. "/a.txt")
    n.fn.writefile({ "x", "foo b" }, folder .. "/b.txt")
    n.command("cd " .. folder)
    n.command("edit a.txt")
    n.command("badd b.txt")
    n.api.nvim_set_option_value("lines", 24, {})
    n.api.nvim_set_option_value("columns", 60, {})
    n.fn.setreg("/", "foo")
    source = n.api.nvim_get_current_win()
    list({ all_buffers = true })
    eq({ "a.txt", "1:1  foo a", "b.txt", "2:1  foo b" }, rows())
    eq(2, n.api.nvim_win_get_cursor(0)[1])
    Helpers.type_keys("G")
    eq("b.txt", n.fn.bufname(n.api.nvim_win_get_buf(source)))
    eq({ 2, 0 }, n.api.nvim_win_get_cursor(source))
    Helpers.type_keys("q")
    eq("a.txt", n.fn.bufname(n.api.nvim_win_get_buf(source)))
  end)

  t.it("a list whose source window closed stays quiet when you move in it, and q wipes it", function()
    searched({ "foo", "x", "  foo" }, "foo")
    list()
    n.command("only")

    Helpers.type_keys("j", "q")

    eq({ 1, "" }, { #n.api.nvim_list_wins(), n.api.nvim_get_option_value("filetype", { buf = 0 }) })
  end)

  t.it("a list whose source window closed moves another window that shows the buffer", function()
    searched({ "foo", "x", "  foo" }, "foo")
    n.command("split")
    list()
    n.api.nvim_win_close(n.fn.win_getid(1), true)

    Helpers.type_keys("j")
    local previewed = n.api.nvim_win_get_cursor(source)
    Helpers.type_keys("<CR>")

    eq({ { 3, 2 }, source, 1 }, { previewed, n.api.nvim_get_current_win(), #n.api.nvim_list_wins() })
  end)

  t.it("Enter opens the match above the list when no window can show it", function()
    searched({ "foo", "x", "  foo" }, "foo")
    local buf = n.api.nvim_get_current_buf()
    list()
    n.command("only")

    Helpers.type_keys("j", "<CR>")

    eq({ buf, { 3, 2 }, 1 }, { n.api.nvim_get_current_buf(), n.api.nvim_win_get_cursor(0), #n.api.nvim_list_wins() })
  end)

  t.it("a window with 'winfixbuf' keeps its buffer, and Enter opens the match in a window of its own", function()
    searched({ "foo a" }, "foo")
    local other = n.api.nvim_create_buf(true, false)
    n.api.nvim_buf_set_lines(other, 0, -1, false, { "x", "foo b" })
    n.api.nvim_set_option_value("winfixbuf", true, { win = source })
    local kept = n.api.nvim_win_get_buf(source)
    list({ all_buffers = true })

    Helpers.type_keys("G")
    local previewed = n.api.nvim_win_get_buf(source)
    Helpers.type_keys("<CR>")

    eq({ kept, kept, other }, { previewed, n.api.nvim_win_get_buf(source), n.api.nvim_get_current_buf() })
    eq({ 2, 0 }, n.api.nvim_win_get_cursor(0))
  end)

  t.it("a match whose buffer was wiped is skipped, and q still closes the list", function()
    searched({ "foo a" }, "foo")
    local other = n.api.nvim_create_buf(true, false)
    n.api.nvim_buf_set_lines(other, 0, -1, false, { "x", "foo b" })
    list({ all_buffers = true })
    n.api.nvim_buf_delete(other, { force = true })

    Helpers.type_keys("G", "<CR>")
    local listing = n.api.nvim_get_option_value("filetype", { buf = 0 })
    Helpers.type_keys("q")

    eq({ "pantry-search", source }, { listing, n.api.nvim_get_current_win() })
  end)

  t.it("q closes the list after the buffer it was opened from was wiped", function()
    searched({ "foo a" }, "foo")
    local first = n.api.nvim_get_current_buf()
    local other = n.api.nvim_create_buf(true, false)
    n.api.nvim_buf_set_lines(other, 0, -1, false, { "x", "foo b" })
    list({ all_buffers = true })
    Helpers.type_keys("G")
    n.api.nvim_buf_delete(first, { force = true })

    Helpers.type_keys("q")

    eq({ source, other }, { n.api.nvim_get_current_win(), n.api.nvim_get_current_buf() })
  end)

  t.it("a match past the end of a buffer that lost lines goes to its last line", function()
    searched({ "foo", "x", "foo" }, "foo")
    list()
    n.api.nvim_buf_set_lines(n.api.nvim_win_get_buf(source), 1, -1, false, {})

    Helpers.type_keys("G")

    eq({ 1, 0 }, n.api.nvim_win_get_cursor(source))
  end)

  t.it("list() in a screen with no room for a split says so and opens nothing", function()
    searched({ "foo", "foo" }, "foo")
    n.api.nvim_set_option_value("lines", 3, {})
    local bufs = #n.api.nvim_list_bufs()

    list()

    eq({ 1, bufs }, { #n.api.nvim_list_wins(), #n.api.nvim_list_bufs() })
    eq("No room for the list of matches", n.api.nvim_exec2("messages", { output = true }).output)
  end)

  t.it("list() in a screen with room for one row shows the row without its title", function()
    searched({ "foo", "foo" }, "foo")
    n.api.nvim_set_option_value("lines", 5, {})

    list()

    eq({ "pantry-search", "" }, {
      n.api.nvim_get_option_value("filetype", { buf = 0 }),
      n.api.nvim_get_option_value("winbar", { win = 0 }),
    })
  end)

  t.it("the list itself gets no hints", function()
    searched({ "foo", "x", "  foo" }, "foo")
    list()
    eq("pantry-search", n.api.nvim_get_option_value("filetype", { buf = 0 }))
    eq("", n.exec_lua([[return require("pantry.search").status()]]))
  end)

  t.it("list = false turns list() and quickfix() off", function()
    n.exec_lua([[require("pantry.search").setup({ scrollbar = false, list = false })]])
    searched({ "foo", "x", "  foo" }, "foo")
    list()
    n.exec_lua([[require("pantry.search").quickfix()]])
    eq(1, #n.api.nvim_list_wins())
    eq({}, n.fn.getqflist())
  end)

  t.it("with nothing searched or nothing found there is no list to open", function()
    n.exec_lua([[
    _G.notices = {}
    vim.notify = function(message)
      table.insert(_G.notices, message)
    end
  ]])
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "foo" })
    list()
    n.fn.setreg("/", "bar")
    list()
    n.exec_lua([[require("pantry.search").quickfix()]])
    eq(1, #n.api.nvim_list_wins())
    eq({ "No search pattern yet", 'No matches for "bar"', 'No matches for "bar"' }, n.exec_lua("return _G.notices"))
  end)

  t.it("a pattern that spans lines says it has no list", function()
    n.exec_lua([[
    _G.notices = {}
    vim.notify = function(message)
      table.insert(_G.notices, message)
    end
  ]])
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "end", "end" })
    n.fn.setreg("/", [[end\nend]])

    list()
    n.exec_lua([[require("pantry.search").quickfix()]])

    eq(1, #n.api.nvim_list_wins())
    eq({ "the pattern spans lines, no list", "the pattern spans lines, no list" }, n.exec_lua("return _G.notices"))
  end)

  t.it("a row keeps the syntax colours of its source line", function()
    searched({ "x = 1", "  local foo = 'a'" }, "foo")
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    n.exec_lua([[vim.treesitter.start()]])
    list()
    local marks = n.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })
    local keyword = vim.tbl_filter(function(mark)
      return mark[4].hl_group == "@keyword.lua"
    end, marks)
    eq(1, #keyword)
    eq({ 0, 5, 10 }, { keyword[1][2], keyword[1][3], keyword[1][4].end_col })
  end)

  t.it("a FileType pantry-search handler runs in the list window and can remap its keys", function()
    n.exec_lua([[
    vim.api.nvim_create_autocmd("FileType", {
      pattern = "pantry-search",
      callback = function(event)
        _G.seen = vim.api.nvim_win_get_buf(0) == event.buf
        vim.keymap.set("n", "q", function() _G.mine = true end, { buffer = event.buf })
      end,
    })
  ]])
    searched({ "foo" }, "foo")
    list()
    Helpers.type_keys("q")
    eq({ true, true }, { n.exec_lua("return _G.seen"), n.exec_lua("return _G.mine") })
  end)

  t.it("the list shows a row per match under its title, each marking only its own match", function()
    local ui = Screen.new(30, 12, nil, n.get_session())
    ui:add_extra_attr_ids({
      search = { background = Screen.colors.Blue1 },
      count = { foreground = Screen.colors.LightBlue },
      title = { bold = true, foreground = Screen.colors.Magenta1 },
    })
    n.command("highlight Search guibg=Blue | highlight CurSearch guibg=Red | highlight CursorLine guibg=NONE")
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "fee fee" })
    Helpers.type_keys("/fee<CR>")

    n.exec_lua([[require("pantry.search").list()]])

    ui:expect([[
      {search:fee} {30:fee} {count: 2/2}                  |
      {1:~                             }|*5
      {2:[No Name] [+]                 }|
      {title:matches for "fee" (2)         }|
      {8:1:1}  {30:fee} fee                  |
      {8:^1:5}  fee {30:fee}                  |
      {3:[Scratch] [-]                 }|
      /fee                          |
    ]])
  end)
end)
