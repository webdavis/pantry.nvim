local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("search follow", function()
  Helpers.new_child([[
    _G.requests = {}
    vim.api.nvim__redraw = function(request)
      table.insert(_G.requests, request)
    end
    require("pantry.search").setup({ scrollbar = false })
  ]])

  local requests = function()
    return n.exec_lua("return _G.requests")
  end

  t.it("a cursor move asks for a redraw only when it reaches another match, and only of the rows between", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "x", "foo bar", "x", "foo", "x", "x" })
    n.fn.setreg("/", "foo")
    n.command("let v:hlsearch = 1")
    n.api.nvim_win_set_cursor(0, { 2, 0 })
    Helpers.type_keys("l")
    n.exec_lua("_G.requests = {}")
    Helpers.type_keys("l", "j", "k")
    eq({}, requests())
    Helpers.type_keys("n")
    eq({ { win = n.api.nvim_get_current_win(), range = { 1, 4 } } }, requests())
  end)
end)
