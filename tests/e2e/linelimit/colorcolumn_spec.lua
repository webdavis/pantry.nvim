local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local long = ("a"):rep(25)

local setup = function()
  n.api.nvim_buf_set_lines(0, 0, -1, false, { long })
  n.exec_lua([[require("pantry.linelimit").setup()]])
end

t.describe("linelimit colorcolumn", function()
  Helpers.new_child()

  t.it("the colorcolumn stripe is hidden and its limit still used", function()
    n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
    n.api.nvim_set_option_value("colorcolumn", "+3", { win = 0 })
    setup()
    eq("", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
    eq(long .. " +3", screen.line(1))
  end)

  t.it("disable() puts the colorcolumn back", function()
    n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
    n.api.nvim_set_option_value("colorcolumn", "+3", { win = 0 })
    setup()
    n.exec_lua([[require("pantry.linelimit").disable()]])
    eq("+3", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
    eq(long, screen.line(1))
  end)

  t.it("a colorcolumn set later is hidden and used", function()
    setup()
    n.command("setlocal colorcolumn=21")
    eq("", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
    eq(long .. " +5", screen.line(1))
  end)

  t.it("a split keeps the limit from colorcolumn", function()
    n.api.nvim_set_option_value("colorcolumn", "21", { win = 0 })
    setup()
    n.command("split")
    eq("", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
    eq(long .. " +5", screen.line(1))
    n.exec_lua([[require("pantry.linelimit").disable()]])
    eq("21", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
  end)

  t.it("a window opened without entering it keeps the limit of the window it came from", function()
    n.api.nvim_set_option_value("colorcolumn", "21", { win = 0 })
    setup()
    n.command("new")
    n.command("setlocal colorcolumn=11")
    n.command("wincmd p")
    local opened = n.api.nvim_open_win(0, false, { split = "right", win = 0 })
    n.exec_lua([[require("pantry.linelimit").disable()]])
    eq("21", n.api.nvim_get_option_value("colorcolumn", { win = opened }))
  end)

  local three_limits = function()
    setup()
    n.command("split | split")
    local wins = n.api.nvim_tabpage_list_wins(0)
    for i, limit in ipairs({ "21", "11", "31" }) do
      n.api.nvim_set_current_win(wins[i])
      n.command("setlocal colorcolumn=" .. limit)
    end
    return wins
  end

  local limit_after_disable = function(win)
    n.exec_lua([[require("pantry.linelimit").disable()]])
    return n.api.nvim_get_option_value("colorcolumn", { win = win })
  end

  t.it("a split made while the cursor is elsewhere keeps the limit of the window it splits", function()
    local wins = three_limits()

    local opened = n.exec_lua(
      [[return vim.api.nvim_win_call(..., function()
        vim.cmd("vsplit")
        return vim.api.nvim_get_current_win()
      end)]],
      wins[1]
    )

    eq("21", limit_after_disable(opened))
  end)

  for _, side in ipairs({ "left", "right", "above", "below" }) do
    t.it("a window opened " .. side .. " of another window keeps the limit of that window", function()
      local wins = three_limits()

      local opened = n.api.nvim_open_win(0, false, { split = side, win = wins[1] })

      eq("21", limit_after_disable(opened))
    end)
  end

  t.it("a window opened at the edge of the screen keeps the limit of the current window", function()
    three_limits()

    local opened = n.api.nvim_open_win(0, false, { split = "left", win = -1 })

    eq("31", limit_after_disable(opened))
  end)

  t.it("a float opened after another window was split keeps the limit of the current window", function()
    local wins = three_limits()
    n.exec_lua([[vim.api.nvim_win_call(..., function() vim.cmd("vsplit") end)]], wins[1])

    local opened = n.api.nvim_open_win(0, false, { relative = "editor", row = 0, col = 0, width = 9, height = 1 })

    eq("31", limit_after_disable(opened))
  end)

  t.it("a window in a new tab keeps the limit from colorcolumn", function()
    n.api.nvim_set_option_value("colorcolumn", "21", { win = 0 })
    setup()
    n.command("tab split")
    eq(long .. " +5", screen.line(2))
  end)

  t.it("a float's own colorcolumn stripe is hidden once the cursor is in it", function()
    setup()
    local float = n.api.nvim_open_win(0, false, { relative = "editor", row = 4, col = 0, width = 40, height = 2 })
    n.api.nvim_set_option_value("colorcolumn", "21", { win = float })
    local preview = n.api.nvim_get_option_value("colorcolumn", { win = float })

    n.api.nvim_set_current_win(float)

    eq({ "21", "" }, { preview, n.api.nvim_get_option_value("colorcolumn", { win = float }) })
    eq(long .. " +5", screen.line(5))
  end)

  t.it("the stripe of a float entered without autocommands is hidden too", function()
    setup()
    local place = { relative = "editor", row = 4, col = 0, width = 40, height = 2, noautocmd = true }
    local float = n.api.nvim_open_win(0, true, place)
    n.command("noautocmd setlocal colorcolumn=21")
    n.command("redraw")

    eq(long .. " +5", screen.line(5))
    eq("", n.api.nvim_get_option_value("colorcolumn", { win = float }))
  end)

  t.it("clearing colorcolumn removes its limit", function()
    n.api.nvim_set_option_value("colorcolumn", "21", { win = 0 })
    setup()
    n.command("setlocal colorcolumn=")
    eq(long, screen.line(1))
  end)

  t.it("a skipped window keeps its colorcolumn", function()
    n.api.nvim_set_option_value("buftype", "nofile", { buf = 0 })
    n.api.nvim_set_option_value("colorcolumn", "21", { win = 0 })
    setup()
    eq("21", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
  end)

  t.it("a colorcolumn set during startup after setup is hidden", function()
    n.clear({
      args = {
        "-u",
        "scripts/minimal_init.lua",
        "-c",
        [[lua require("pantry.linelimit").setup(); vim.o.colorcolumn = "21"]],
      },
    })
    eq("", n.api.nvim_get_option_value("colorcolumn", { win = 0 }))
  end)
end)
