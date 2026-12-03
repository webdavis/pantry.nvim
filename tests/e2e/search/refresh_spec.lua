local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("search refresh", function()
  Helpers.new_child()

  local searched = function(lines, pattern)
    n.api.nvim_set_option_value("lines", 12, {})
    n.api.nvim_set_option_value("columns", 40, {})
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    n.fn.setreg("/", pattern)
    n.command("let v:hlsearch = 1")
  end

  local refresh = function(opts)
    n.exec_lua([[require("pantry.search.refresh")(...)]], opts or { map = { min_width = 0, min_height = 0 } })
  end

  local floats = function()
    return vim.tbl_filter(function(win)
      return n.api.nvim_win_get_config(win).relative ~= ""
    end, n.api.nvim_list_wins())
  end

  t.it("refresh publishes the status of the current window", function()
    n.exec_lua([[
    _G.fired = 0
    vim.api.nvim_create_autocmd("User", {
      pattern = "PantrySearch",
      callback = function()
        _G.fired = _G.fired + 1
      end,
    })
  ]])
    searched({ "foo", "x", "foo" }, "foo")
    refresh({ map = false })
    refresh({ map = false })
    eq(1, n.exec_lua("return _G.fired"))
    n.command("nohlsearch")
    refresh({ map = false })
    eq(2, n.exec_lua("return _G.fired"))
  end)

  t.it("refresh shows the map in every window that shows matches and hides it after", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    n.command("split")
    refresh()
    eq(2, #floats())
    local buf = n.api.nvim_win_get_buf(floats()[1])
    local groups = vim.tbl_map(function(mark)
      return mark[4].hl_group:gsub("^PantrySearchMap", "")
    end, n.api.nvim_buf_get_extmarks(buf, -1, 0, -1, { details = true }))
    eq({ "Current", "Thumb", "", "Thumb" }, groups)
    n.command("nohlsearch")
    refresh()
    eq(0, #floats())
  end)

  t.it("map = false shows no map", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    refresh({ map = false })
    eq(0, #floats())
  end)

  t.it("refresh raises 'maxsearchcount' only for a search that has more matches", function()
    searched({ "foo", "x" }, "foo")
    refresh({ map = false })
    eq(999, n.api.nvim_get_option_value("maxsearchcount", {}))
    n.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(("foo\n"):rep(1200), "\n"))
    refresh({ map = false })
    eq(1200, n.api.nvim_get_option_value("maxsearchcount", {}))
  end)

  t.it("refresh leaves 'maxsearchcount' alone for more matches than Neovim can count", function()
    searched(vim.split(("foo\n"):rep(12000), "\n"), "foo")
    refresh({ map = false })
    eq(999, n.api.nvim_get_option_value("maxsearchcount", {}))
    eq("1/12000", n.exec_lua("return require('pantry.search.status').text(require('pantry.search.view').of(0, {}))"))
  end)

  t.it("refresh shows the map only in a window with room, by its text width", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    n.api.nvim_set_option_value("lines", 14, {})
    n.api.nvim_set_option_value("columns", 84, {})
    n.api.nvim_set_option_value("number", true, { win = 0 })
    refresh({ map = true })
    eq(1, #floats())
    n.api.nvim_set_option_value("numberwidth", 6, { win = 0 })
    refresh({ map = true })
    eq(0, #floats())
    n.api.nvim_set_option_value("number", false, { win = 0 })
    n.api.nvim_set_option_value("lines", 10, {})
    refresh({ map = true })
    eq(0, #floats())
    n.api.nvim_set_option_value("lines", 14, {})
    refresh({ map = true })
    eq(1, #floats())
  end)

  t.it("refresh remembers where the cursor is, so the first jump can be told as a wrap", function()
    searched({ "foo", "x", "foo" }, "foo")
    refresh({ map = false })
    n.exec_lua([[
    _G.notices = {}
    vim.notify = function(message)
      table.insert(_G.notices, message)
    end
    local win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_cursor(win, { 3, 0 })
    require("pantry.search.wrap").follow(win, require("pantry.search.view").of(win, {}), "up")
  ]])
    eq({ "Search hit the top and continued at the bottom" }, n.exec_lua("return _G.notices"))
  end)
end)
