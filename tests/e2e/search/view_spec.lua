local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("search view", function()
  Helpers.new_child([[require("pantry.search").setup({ scrollbar = false })]])

  local searched = function(lines, pattern)
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    n.fn.setreg("/", pattern)
    n.command("let v:hlsearch = 1")
  end

  local status = function(win)
    return n.exec_lua([[return vim.api.nvim_win_call(..., require("pantry.search").status)]], win)
  end

  t.it("a floating window is left alone", function()
    searched({ "foo", "x", "foo" }, "foo")
    local float = n.api.nvim_open_win(0, false, { relative = "editor", row = 1, col = 1, width = 10, height = 2 })
    eq("1/2", status(n.api.nvim_get_current_win()))
    eq("", status(float))
  end)

  t.it("a float that shows a file counts once the cursor is in it, and keeps its labels when it leaves", function()
    searched({ "foo", "x", "foo" }, "foo")
    local float = n.api.nvim_open_win(0, true, { relative = "editor", row = 1, col = 1, width = 10, height = 2 })
    local inside = status(float)

    n.command("wincmd p")

    eq({ "1/2", "1/2" }, { inside, status(float) })
  end)

  t.it("a float with a scratch buffer is left alone", function()
    searched({ "foo", "x", "foo" }, "foo")
    local scratch = n.api.nvim_create_buf(false, true)
    n.api.nvim_buf_set_lines(scratch, 0, -1, false, { "foo" })

    local float = n.api.nvim_open_win(scratch, true, { relative = "editor", row = 1, col = 1, width = 10, height = 2 })

    eq("", status(float))
  end)

  t.it("a window whose filetype is in skip is left alone", function()
    searched({ "foo", "x", "foo" }, "foo")
    local win = n.api.nvim_get_current_win()
    n.api.nvim_set_option_value("filetype", "qf", { buf = 0 })
    local quickfix = status(win)

    n.exec_lua([[require("pantry.search").setup({ scrollbar = false, skip = {} })]])

    eq({ "", "1/2" }, { quickfix, status(win) })
  end)

  t.it("a terminal gets its labels until you type in it", function()
    searched({ "foo", "x", "foo" }, "foo")
    n.command("split | terminal echo foo; sleep 60")
    local win = n.api.nvim_get_current_win()
    t.retry(nil, 2000, function()
      eq("foo", n.api.nvim_buf_get_lines(0, 0, 1, false)[1])
    end)
    local reading = status(win)

    Helpers.type_keys("i")

    eq({ "1/1", "" }, { reading, status(win) })
  end)

  t.it("the current index agrees with Neovim across the buffer", function()
    local lines = { "x", "foo", "x x", "foo foo x", "x" }
    searched(lines, "foo")
    local win = n.api.nvim_get_current_win()

    local positions = {}
    for row, line in ipairs(lines) do
      for col = 0, #line - 1 do
        n.api.nvim_win_set_cursor(win, { row, col })
        positions[#positions + 1] = {
          row,
          col,
          n.fn.searchcount().current,
          tonumber(status(win):match("^%d+")),
        }
      end
    end

    for _, at in ipairs(positions) do
      eq({ at[1], at[2], at[3] }, { at[1], at[2], at[4] })
    end
  end)

  t.it("changing 'ignorecase' refreshes the matches without a text edit", function()
    n.command("set noignorecase")
    searched({ "foo Foo" }, "foo")
    local win = n.api.nvim_get_current_win()
    eq("1/1", status(win))

    n.command("set ignorecase nosmartcase")

    eq("1/2", status(win))
  end)

  t.it("a view holds only the matches inside the scope", function()
    searched({ "local foo = 'foo' -- foo" }, "foo")
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    n.exec_lua([[vim.treesitter.start()]])
    n.api.nvim_win_set_cursor(0, { 1, 21 })

    n.exec_lua([[require("pantry.search").syntax("comments")]])

    eq("1/1 comments", status(n.api.nvim_get_current_win()))
  end)

  t.it("starting Tree-sitter refreshes a previously empty comment scope", function()
    searched({ "local foo = 1 -- foo" }, "foo")
    n.api.nvim_win_set_cursor(0, { 1, 17 })
    n.exec_lua([[require("pantry.search").syntax("comments")]])
    local win = n.api.nvim_get_current_win()
    eq("0/0 comments", status(win))

    n.exec_lua([[vim.treesitter.start(0, "lua")]])

    eq("1/1 comments", status(win))
  end)
end)
