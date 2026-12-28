local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("search refresh", function()
  Helpers.new_child([[require("pantry.search").setup({ scrollbar = { min_width = 0, min_height = 0 } })]])

  local searched = function(lines, pattern)
    n.api.nvim_set_option_value("lines", 12, {})
    n.api.nvim_set_option_value("columns", 40, {})
    n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    n.fn.setreg("/", pattern)
    n.command("let v:hlsearch = 1")
  end

  local refresh = function()
    n.command("redraw")
  end

  local setup = function(scrollbar)
    n.exec_lua([[require("pantry.search").setup({ scrollbar = ... })]], scrollbar)
  end

  local floats = function()
    return vim.tbl_filter(function(win)
      return n.api.nvim_win_get_config(win).relative ~= ""
    end, n.api.nvim_list_wins())
  end

  local bar_of = function(win)
    return vim.iter(floats()):map(n.api.nvim_win_get_config):find(function(config)
      return config.win == win
    end)
  end

  t.it("refresh publishes the status of the current window", function()
    setup(false)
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
    refresh()
    refresh()
    eq(1, n.exec_lua("return _G.fired"))
    n.command("nohlsearch")
    refresh()
    eq(2, n.exec_lua("return _G.fired"))
  end)

  t.it("refresh shows the scrollbar in every window that shows matches and hides it after", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    n.command("split")
    refresh()
    eq(2, #floats())
    n.command("nohlsearch")
    refresh()
    eq(0, #floats())
  end)

  t.it("the scrollbar stays open through :only and :fclose", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    refresh()
    local before = floats()

    n.command("only")
    n.command("silent! fclose")

    eq(before, floats())
  end)

  t.it("the scrollbar waits for the end of a completion that lets no window change", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    refresh()
    n.exec_lua([[
      _G.complete = function(find_start)
        if find_start == 1 then
          return 0
        end
        vim.v.hlsearch = 0
        vim.cmd("redraw!")
        vim.wait(50)
        _G.completed = true
        return { "foo" }
      end
      vim.bo.completefunc = "v:lua.complete"
    ]])

    Helpers.type_keys("i<C-x><C-u>")
    t.retry(nil, 2000, function()
      eq(true, n.exec_lua("return _G.completed"))
    end)
    Helpers.type_keys("<Esc>")
    n.command("nohlsearch")
    refresh()

    eq({ "", {} }, { n.api.nvim_exec2("messages", { output = true }).output, floats() })
  end)

  t.it("a scrollbar that cannot open during a completion makes one buffer and leaves none behind", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    n.command("nohlsearch")
    refresh()
    n.exec_lua([[
      _G.complete = function(find_start)
        if find_start == 1 then
          return 0
        end
        _G.before = #vim.api.nvim_list_bufs()
        vim.v.hlsearch = 1
        for _ = 1, 5 do
          vim.cmd("redraw!")
          vim.wait(20)
        end
        _G.after = #vim.api.nvim_list_bufs()
        return { "foo" }
      end
      vim.bo.completefunc = "v:lua.complete"
    ]])

    Helpers.type_keys("i<C-x><C-u>")
    t.retry(nil, 2000, function()
      eq("number", n.exec_lua("return type(_G.after)"))
    end)

    Helpers.type_keys("<Esc>")
    n.command("nohlsearch")
    refresh()

    eq({ 1, 0 }, n.exec_lua("return { _G.after - _G.before, #vim.api.nvim_list_bufs() - _G.before }"))
  end)

  t.it("the scrollbar of a split lies under every pop-up", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    refresh()

    eq(1, bar_of(n.api.nvim_get_current_win()).zindex)
  end)

  t.it("a zoomed float gets a scrollbar of its own, above the float", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    refresh()
    local place = { relative = "editor", row = 0, col = 0, width = 40, height = 8, zindex = 60 }
    local zoomed = n.api.nvim_open_win(0, true, place)
    refresh()

    local bar = bar_of(zoomed)
    eq({ 61, "NE", 40, 8 }, { bar.zindex, bar.anchor, bar.col, bar.height })
  end)

  t.it("the scrollbar ends at the last line of text in a window with a winbar", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    n.api.nvim_set_option_value("winbar", "title", { win = 0 })
    refresh()

    eq(n.api.nvim_win_get_height(0) - 1, bar_of(n.api.nvim_get_current_win()).height)
  end)

  t.it("the scrollbar hides with the float it belongs to", function()
    searched({ "foo", "x", "foo", "x" }, "foo")
    local place = { relative = "editor", row = 0, col = 0, width = 40, height = 8 }
    local zoomed = n.api.nvim_open_win(0, true, place)
    refresh()

    n.api.nvim_win_set_config(zoomed, { hide = true })
    refresh()

    eq(true, bar_of(zoomed).hide)
  end)

  t.it("scrollbar = false shows no scrollbar", function()
    setup(false)
    searched({ "foo", "x", "foo", "x" }, "foo")
    refresh()
    eq(0, #floats())
  end)

  t.it("refresh raises 'maxsearchcount' only for a search that has more matches", function()
    setup(false)
    searched({ "foo", "x" }, "foo")
    refresh()
    eq(999, n.api.nvim_get_option_value("maxsearchcount", {}))
    n.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(("foo foo\n"):rep(600), "\n"))
    refresh()
    eq(1200, n.api.nvim_get_option_value("maxsearchcount", {}))
  end)

  t.it("refresh leaves 'maxsearchcount' alone for more matches than Neovim can count", function()
    setup(false)
    searched(vim.split(("foo\n"):rep(12000), "\n"), "foo")
    refresh()
    local total = n.exec_lua([[return require("pantry.search").status()]]):match("%d+$")
    eq(999, n.api.nvim_get_option_value("maxsearchcount", {}))
    eq(true, tonumber(total) >= 1000)
  end)

  t.it("refresh shows the scrollbar only in a window with room, by its text width", function()
    setup(true)
    searched({ "foo", "x", "foo", "x" }, "foo")
    n.api.nvim_set_option_value("lines", 14, {})
    n.api.nvim_set_option_value("columns", 84, {})
    n.api.nvim_set_option_value("number", true, { win = 0 })
    refresh()
    eq(1, #floats())
    n.api.nvim_set_option_value("numberwidth", 6, { win = 0 })
    refresh()
    eq(0, #floats())
    n.api.nvim_set_option_value("number", false, { win = 0 })
    n.api.nvim_set_option_value("lines", 10, {})
    refresh()
    eq(0, #floats())
    n.api.nvim_set_option_value("lines", 14, {})
    refresh()
    eq(1, #floats())
  end)
end)
