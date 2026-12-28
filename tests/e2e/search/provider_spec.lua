local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

t.describe("search provider", function()
  Helpers.new_child([[require("pantry.search").setup({ scrollbar = false, hints = true, badge = false })]])

  local setup = function(opts)
    n.exec_lua([[require("pantry.search").setup(...)]], opts)
  end

  local searched = function(lines, pattern)
    n.api.nvim_set_option_value("lines", 10, {})
    n.api.nvim_set_option_value("columns", 40, {})
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    n.fn.setreg("/", pattern)
    n.command("let v:hlsearch = 1")
  end

  t.it("moving the cursor counts again", function()
    searched({ "foo", "x", "foo" }, "foo")
    eq("foo  1/2", screen.line(1))
    Helpers.type_keys("j")
    eq("foo  1/2  ↑ 1N", screen.line(1))
  end)

  t.it("a closed fold shows how many matches it hides", function()
    searched({ "x", "foo", "foo foo", "x" }, "foo")
    n.command("2,3fold")
    eq(" 3 matches", screen.line(2):sub(-10))
    n.command("normal! zR")
    eq("foo foo  ↓ 2n", screen.line(3))
  end)

  t.it("folds = false leaves a closed fold as it is", function()
    n.exec_lua([[require("pantry.search").setup({ folds = false, scrollbar = false, hints = true, badge = false })]])
    searched({ "x", "foo", "foo foo", "x" }, "foo")
    n.command("2,3fold")
    eq(("·"):rep(5), screen.line(2):sub(-10))
  end)

  t.it("the labels of a terminal go away on the screen when you type in it or leave it", function()
    setup({ position = false, badge = false, hints = true, scrollbar = false })
    searched({ "x" }, "foo")
    n.command("split | terminal printf 'foo\\nfoo'; sleep 60")
    local find_text = function()
      eq("foo", n.api.nvim_buf_get_lines(0, 1, 2, false)[1])
    end
    t.retry(nil, 2000, find_text)
    n.api.nvim_win_set_cursor(0, { 1, 0 })
    local reading = screen.line(2)

    Helpers.type_keys("i")
    local typing = screen.line(2)
    Helpers.type_keys("<C-\\><C-n>")
    n.api.nvim_win_set_cursor(0, { 1, 0 })
    local again = screen.line(2)
    n.command("wincmd p")

    eq({ "foo  ↓ 1n", "foo", "foo  ↓ 1n", "foo" }, { reading, typing, again, screen.line(2) })
  end)

  t.it("wrap_notice = false stays quiet when a search wraps", function()
    n.exec_lua([[
    _G.notices = {}
    vim.notify = function(message)
      table.insert(_G.notices, message)
    end
  ]])
    searched({ "foo", "x", "foo" }, "foo")
    Helpers.type_keys("n", "n")
    eq({ "Search hit the bottom and continued at the top" }, n.exec_lua("return _G.notices"))
    setup({ wrap_notice = false, scrollbar = false })
    Helpers.type_keys("n", "n")
    eq(1, n.exec_lua("return #_G.notices"))
  end)

  t.it("the hints are off until they are asked for", function()
    setup({ scrollbar = false, badge = false })
    searched({ "foo", "x", "foo" }, "foo")
    eq("foo", screen.line(3))
    setup({ hints = true, scrollbar = false, badge = false })
    eq("foo  ↓ 1n", screen.line(3))
  end)

  t.it("toggle() turns a piece on or off while Neovim runs", function()
    searched({ "foo", "x", "foo" }, "foo")
    eq("foo  ↓ 1n", screen.line(3))
    n.exec_lua([[require("pantry.search").toggle("hints")]])
    eq("foo", screen.line(3))
    n.exec_lua([[require("pantry.search").toggle("hints")]])
    eq("foo  ↓ 1n", screen.line(3))
  end)

  t.it("the badge sits at the top right corner of the window while a search shows", function()
    setup({ scrollbar = false, badge = true })
    searched({ "x", "foo", "foo" }, "foo")
    eq("x" .. (" "):rep(35) .. "0/2", screen.line(1))
    n.command("nohlsearch")
    eq("x", screen.line(1))
  end)

  t.it("the badge stays off a top line that ends with the count", function()
    setup({ scrollbar = false, badge = true })
    searched({ "foo", "x" }, "foo")

    local top = screen.line(1)

    eq("foo  1/1", top)
  end)

  t.it("the badge stays in the corner when the window scrolls", function()
    setup({ scrollbar = false, badge = true })
    local lines = { "x", "foo" }
    for row = 3, 40 do
      lines[row] = "x"
    end
    searched(lines, "foo")
    n.api.nvim_win_set_cursor(0, { 6, 0 })
    eq("1/1", screen.line(1):sub(-3))
    Helpers.type_keys("<C-e>", "<C-e>")
    eq("1/1", screen.line(1):sub(-3))
  end)

  t.it("numbers = true puts the index of each match right after it and moves the text along", function()
    setup({ numbers = true, scrollbar = false, badge = false, position = false })
    searched({ "foo bar foo", "x" }, "foo")
    eq("foo‹1› bar foo‹2›", screen.line(1))
    Helpers.type_keys("n")
    eq("foo‹1› bar foo‹2›", screen.line(1))
    setup({ scrollbar = false, badge = false, position = false })
    eq("foo bar foo", screen.line(1))
  end)

  t.it("the number of a match that ends its line sits right after it, before the count", function()
    setup({ numbers = true, scrollbar = false, badge = false })
    searched({ "foo", "x foo" }, "foo")
    eq("foo‹1›  1/2", screen.line(1))
    eq("x foo‹2›", screen.line(2))
  end)

  t.it("the count comes right after the line, before the virtual text of another plugin", function()
    setup({})
    searched({ "foo", "foo" }, "foo")
    local text = { { ("V"):rep(35), "Error" } }
    local other = n.api.nvim_create_namespace("other plugin")
    n.api.nvim_buf_set_extmark(0, other, 0, 0, { virt_text = text, virt_text_pos = "eol", priority = 100 })
    eq("foo  1/2 " .. ("V"):rep(31), screen.line(1))
  end)

  t.it("the count leaves room for the numbers in front of it", function()
    n.api.nvim_set_option_value("columns", 12, {})
    setup({ numbers = true, scrollbar = false, badge = false })
    searched({ "a foo", "foo" }, "foo")
    eq("a foo‹1›", screen.line(1))
  end)
end)
