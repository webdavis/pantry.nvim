local t = require("test.testutil")
local Helpers = require("tests.helpers")
local header = require("tests.helpers.sticky_header")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local scroll_to = header.scroll_to

local open_float = function(config, buf, enter)
  local place = { relative = "editor", row = 0, col = 0, width = 80, height = 22, zindex = 40 }
  return n.api.nvim_open_win(buf or 0, enter ~= false, vim.tbl_extend("force", place, config or {}))
end

-- Gives the windows that have a header, in the order they opened.
local headed_windows = function()
  return n.exec_lua([[
    local windows = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.w[win].pantry_sticky_context then
        windows[#windows + 1] = vim.api.nvim_win_get_config(win).win
      end
    end
    table.sort(windows)
    return windows
  ]])
end

t.describe("sticky-context header and floating windows", function()
  Helpers.new_child([[
    require("pantry.sticky-context").setup()
    vim.o.scrolloff = 0
  ]])

  t.before_each(function()
    header.open_source()
    scroll_to(6, 10)
  end)

  t.it("stays under a float that covers its window", function()
    local notes = n.api.nvim_create_buf(false, true)
    n.api.nvim_buf_set_lines(notes, 0, -1, false, { "notes" })

    open_float(nil, notes)

    t.retry(nil, 1000, function()
      eq("notes", screen.line(1):match("%a+"))
    end)
  end)

  t.it("shows in a float that shows code, and follows its cursor", function()
    open_float()

    scroll_to(5, 11)

    eq({ "8 M.run = function(items)", "7   for _, item in ipairs(items) do" }, { screen.line(1), screen.line(2) })
  end)

  t.it("goes away when its float turns to a scratch buffer", function()
    open_float()
    scroll_to(5, 11)
    eq("8 M.run = function(items)", screen.line(1))
    local scratch = n.api.nvim_create_buf(false, true)
    n.api.nvim_buf_set_lines(scratch, 0, -1, false, header.SOURCE)
    n.api.nvim_set_option_value("filetype", "lua", { buf = scratch })

    n.api.nvim_win_set_buf(0, scratch)
    scroll_to(5, 11)

    t.matches("5     if item.ready then", screen.line(1))
  end)

  t.it("shows in a preview only once the cursor is in it", function()
    local buf = n.api.nvim_get_current_buf()
    n.command("enew")
    local preview = open_float(nil, buf, false)
    n.api.nvim_set_option_value("number", true, { win = preview })
    n.exec_lua(
      [[
      local preview = ...
      vim.api.nvim_win_call(preview, function()
        vim.fn.winrestview({ topline = 5, lnum = 11 })
      end)
    ]],
      preview
    )
    eq("5     if item.ready then", screen.line(1))

    n.api.nvim_set_current_win(preview)

    eq("8 M.run = function(items)", screen.line(1))
  end)

  t.it("shows in no preview that a plugin scrolls and gives a filetype", function()
    local buf = n.api.nvim_create_buf(true, false)
    n.api.nvim_buf_set_lines(buf, 0, -1, false, header.SOURCE)
    local preview = open_float(nil, buf, false)

    n.exec_lua(
      [[
      local preview, buf = ...
      vim.api.nvim_win_call(preview, function()
        vim.fn.winrestview({ topline = 6, lnum = 10 })
        vim.bo[buf].filetype = "lua"
      end)
    ]],
      preview,
      buf
    )
    n.command("redraw")

    eq({ n.api.nvim_get_current_win() }, headed_windows())
  end)

  t.it("shows in a float that you left, once it scrolls", function()
    local split = n.api.nvim_get_current_win()
    local float = open_float()
    scroll_to(1, 1)
    n.api.nvim_set_current_win(split)

    n.exec_lua(
      [[
      vim.api.nvim_win_call(..., function()
        vim.fn.winrestview({ topline = 6, lnum = 10 })
      end)
    ]],
      float
    )

    t.retry(nil, 1000, function()
      n.command("redraw")
      eq({ split, float }, headed_windows())
    end)
  end)

  t.it("shows at once when you switch the jar on in a float", function()
    local split = n.api.nvim_get_current_win()
    n.exec_lua([[require("pantry.sticky-context").disable()]])
    local float = open_float()
    n.fn.winrestview({ topline = 6, lnum = 10 })

    n.exec_lua([[require("pantry.sticky-context").enable()]])

    eq({ split, float }, headed_windows())
  end)

  t.it("shows in no float that the cursor cannot be moved to by hand", function()
    local split = n.api.nvim_get_current_win()

    open_float({ focusable = false })
    scroll_to(6, 10)

    eq({ split }, headed_windows())
  end)

  t.it("goes to the pinned line under a click in a float with a border", function()
    n.api.nvim_set_option_value("mouse", "a", {})
    open_float({ width = 70, height = 18, border = "single" })
    scroll_to(5, 11)
    t.matches("7   for _, item in ipairs%(items%) do", screen.line(3))

    n.api.nvim_input_mouse("left", "press", "", 0, 2, 10)
    n.api.nvim_input_mouse("left", "release", "", 0, 2, 10)

    eq(4, n.api.nvim_win_get_cursor(0)[1])
  end)

  t.it("goes to the pinned line under a click in a split with a winbar", function()
    n.api.nvim_set_option_value("mouse", "a", {})
    n.api.nvim_set_option_value("winbar", "bar", { win = 0 })
    scroll_to(5, 11)
    t.matches("7   for _, item in ipairs%(items%) do", screen.line(3))

    n.api.nvim_input_mouse("left", "press", "", 0, 2, 10)
    n.api.nvim_input_mouse("left", "release", "", 0, 2, 10)

    eq(4, n.api.nvim_win_get_cursor(0)[1])
  end)

  t.it("leaves only the header of the split behind when the float closes", function()
    local split = n.api.nvim_get_current_win()
    open_float()
    scroll_to(5, 11)

    n.command("close")

    eq({ split }, headed_windows())
    eq("7 M.run = function(items)", screen.line(1))
  end)

  t.it("stays when :fclose closes the floats over it", function()
    t.skip(n.fn.exists("+winpinned") == 0, "this Neovim has no 'winpinned'")
    open_float(nil, n.api.nvim_create_buf(false, true), false)

    n.command("fclose")

    eq("7 M.run = function(items)", screen.line(1))
  end)

  t.it("hides with its float and comes back with it", function()
    local float = open_float()
    scroll_to(5, 11)
    local first_line = function()
      n.command("redraw")
      n.exec_lua("vim.wait(20)")
      return screen.line(1)
    end

    n.api.nvim_win_set_config(float, { hide = true })
    local hidden = first_line()
    n.api.nvim_win_set_config(float, { hide = false })

    eq({ "7 M.run = function(items)", "8 M.run = function(items)" }, { hidden, first_line() })
  end)

  t.it("stays above its float when the float is raised", function()
    local float = open_float()
    scroll_to(5, 11)

    n.api.nvim_win_set_config(float, { zindex = 90 })
    n.command("redraw")
    n.exec_lua("vim.wait(20)")

    eq("8 M.run = function(items)", screen.line(1))
  end)

  t.it("stays under a pop-up that sits lower than most", function()
    local notes = n.api.nvim_create_buf(false, true)
    n.api.nvim_buf_set_lines(notes, 0, -1, false, { "notes" })

    open_float({ zindex = 5 }, notes, false)

    eq("notes", screen.line(1):match("%a+"))
  end)

  t.it("moves with its float", function()
    local float = open_float({ width = 60, height = 12, row = 3, col = 5 })
    scroll_to(5, 11)
    n.command("redraw")

    n.api.nvim_win_set_config(float, { relative = "editor", row = 6, col = 10 })
    n.command("redraw")
    n.exec_lua("vim.wait(20)")
    n.command("redraw")

    eq(12, screen.line(7):find("8 M.run = function(items)", 1, true))
  end)

  t.it("makes way for a pop-up at the level of its float while the cursor is in it", function()
    local split = n.api.nvim_get_current_win()
    local float = open_float()
    scroll_to(6, 10)
    local alone = headed_windows()
    local notes = n.api.nvim_create_buf(false, true)

    local over = open_float({ row = 1, col = 20, width = 20, height = 3 }, notes)
    n.command("redraw")
    local covered = headed_windows()
    n.api.nvim_win_close(over, true)
    n.command("redraw")
    local uncovered = headed_windows()
    open_float({ row = 12, col = 20, width = 20, height = 3 }, notes)
    n.command("redraw")

    eq({ split, float }, alone)
    eq({ split }, covered)
    eq({ split, float }, uncovered)
    eq({ split, float }, headed_windows())
  end)

  t.it("makes way for a pop-up that moves over it while the cursor is in the pop-up", function()
    local split = n.api.nvim_get_current_win()
    local float = open_float()
    scroll_to(6, 10)
    local over = open_float({ row = 12, col = 20, width = 20, height = 3 }, n.api.nvim_create_buf(false, true))
    n.command("redraw")
    local below = headed_windows()

    n.api.nvim_win_set_config(over, { relative = "editor", row = 1, col = 20 })
    n.command("redraw")
    n.exec_lua("vim.wait(20)")

    eq({ { split, float }, { split } }, { below, headed_windows() })
  end)
end)
