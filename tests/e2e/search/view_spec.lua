local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("search view", function()
  Helpers.new_child()

  local searched = function(lines, pattern)
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    n.fn.setreg("/", pattern)
    n.command("let v:hlsearch = 1")
  end

  local view = function(win)
    return n.exec_lua([[return require("pantry.search.view").of(..., {})]], win)
  end

  t.it("a floating window is left alone", function()
    searched({ "foo", "x", "foo" }, "foo")
    local float = n.api.nvim_open_win(0, false, { relative = "editor", row = 1, col = 1, width = 10, height = 2 })
    eq(1, view(n.api.nvim_get_current_win()).place.current)
    eq(vim.NIL, view(float))
  end)

  t.it("a view holds only the matches inside the scope", function()
    searched({ "local foo = 'foo' -- foo" }, "foo")
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    n.exec_lua([[vim.treesitter.start()]])
    n.exec_lua([[require("pantry.search.scope").syntax("comments")]])
    eq({ { row = 0, col = 21, end_col = 24 } }, view(n.api.nvim_get_current_win()).matches)
  end)
end)
