local t = require("test.testutil")
local Helpers = require("tests.helpers")
local header = require("tests.helpers.sticky_header")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local mark = function(line, options)
  n.exec_lua(
    [[
    local line, options = ...
    vim.api.nvim_buf_set_extmark(0, vim.api.nvim_create_namespace("test"), line - 1, 0, options)
  ]],
    line,
    options
  )
end

local virtual_lines = function(count)
  local lines = {}
  for index = 1, count do
    lines[index] = { { "virtual " .. index } }
  end
  return lines
end

t.describe("sticky-context header and the rows on the screen", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.before_each(header.open_source)

  t.it("leaves the cursor visible when lines above it are concealed", function()
    n.exec_lua([[vim.wo.conceallevel, vim.wo.concealcursor = 2, "n"]])
    for line = 6, 9 do
      mark(line, { end_col = 1, conceal_lines = "" })
    end

    header.scroll_to(6, 10)

    eq("10       item:close()", screen.line(1))
  end)

  t.it("counts the virtual lines above the first line of the window as room", function()
    mark(5, { virt_lines = virtual_lines(3), virt_lines_above = true })

    n.fn.winrestview({ topline = 5, topfill = 3, lnum = 6 })
    n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])

    eq("3 M.run = function(items)", screen.line(1))
    t.matches("^6 ", (screen.line(5)))
  end)

  t.it("leaves the cursor visible under a first line that is scrolled off in part", function()
    n.api.nvim_set_option_value("smoothscroll", true, { win = 0 })
    n.api.nvim_buf_set_lines(0, 5, 6, false, { "      item:go('" .. ("long "):rep(50) .. "')" })

    n.fn.winrestview({ topline = 6, skipcol = 160, lnum = 8 })
    n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])

    local cursor = n.fn.screenpos(0, 8, 1).row
    t.matches("^8 ", (screen.line(cursor)))
  end)

  t.it("leaves a block that virtual lines push below the header to the window", function()
    mark(3, { virt_lines = virtual_lines(3) })

    header.scroll_to(3, 9)

    eq({ "6 M.run = function(items)", "run: 11 lines" }, { screen.line(1), screen.line(2) })
    eq({ "virtual 3", "4   for _, item in ipairs(items) do" }, { screen.line(4), screen.line(5) })
  end)

  t.it("makes room again when virtual lines appear and go", function()
    n.api.nvim_set_option_value("scrolloff", 0, {})
    header.scroll_to(5, 6)
    local before = screen.line(1)
    mark(5, { virt_lines = virtual_lines(3) })
    n.command("redraw")
    n.exec_lua("vim.wait(20)")

    eq({ "5     if item.ready then", "3 M.run = function(items)" }, { before, screen.line(1) })
  end)

  t.it("pins a block that a fold brings up under the header", function()
    n.api.nvim_buf_set_lines(0, 3, 3, false, { "  local a = 1", "  local b = 2", "  local c = 3" })
    n.command("4,6fold")

    header.scroll_to(4, 13)

    eq("6   for _, item in ipairs(items) do", screen.line(2))
  end)

  t.it("leaves a deep block below a full header to the window", function()
    n.exec_lua([[require("pantry.sticky-context").setup({ height = 1 })]])
    n.api.nvim_buf_set_lines(
      0,
      5,
      5,
      false,
      { "      if a then", "        if b then", "          c()", "        end", "      end" }
    )

    header.scroll_to(4, 8)

    eq({ "+3", "7         if b then" }, { screen.line(3):match("%+%d+"), screen.line(4) })
  end)

  t.it("leaves a row of a small window that is not current", function()
    n.api.nvim_set_option_value("splitkeep", "screen", {})
    header.scroll_to(6, 12)
    local upper = n.api.nvim_get_current_win()
    n.command("belowright split")

    n.api.nvim_win_set_height(upper, 3)
    n.command("redraw")
    n.exec_lua("vim.wait(20)")
    n.command("redraw")

    t.matches("M.run", (screen.line(1)))
    t.matches("item", (screen.line(3)))
  end)
end)
