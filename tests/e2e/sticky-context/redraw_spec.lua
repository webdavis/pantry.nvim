local t = require("test.testutil")
local Helpers = require("tests.helpers")
local header = require("tests.helpers.sticky_header")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

t.describe("sticky-context header when the cursor does not move", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  local shows_after_redraw = function(text)
    n.command("redraw")
    return header.shows(text, 50)
  end

  t.before_each(function()
    header.open_source()
    header.scroll_to(6, 10)
  end)

  t.it("goes away when the filetype has no parser, and comes back with one that has", function()
    n.api.nvim_set_option_value("filetype", "text", { buf = 0 })
    local in_text = header.shows("M.run", 50)
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    local in_lua = header.shows("M.run", 50)

    eq({ false, true }, { in_text, in_lua })
  end)

  t.it("keeps a colour on every part when the colorscheme changes", function()
    n.command("colorscheme habamax")

    local colourless = n.exec_lua([[
      local colourless = {}
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.w[win].pantry_sticky_context then
          local marks = vim.api.nvim_buf_get_extmarks(vim.api.nvim_win_get_buf(win), -1, 0, -1, { details = true })
          for _, mark in ipairs(marks) do
            local group = mark[4].hl_group
            if group:find("^PantryStickyContext") and not next(vim.api.nvim_get_hl(0, { name = group, link = false })) then
              colourless[group] = true
            end
          end
        end
      end
      return vim.tbl_keys(colourless)
    ]])
    eq({}, colourless)
  end)

  t.it("counts the lines again when a fold opens or closes", function()
    n.command("7,9fold")
    local closed = shows_after_redraw("  5 M.run")
    n.command("7foldopen")
    local open = shows_after_redraw("  7 M.run")

    eq({ true, true }, { closed, open })
  end)

  t.it("counts the lines again when a fold above the window opens", function()
    n.command("4,5fold")
    local closed = shows_after_redraw("  6 M.run")
    n.command("4foldopen")

    eq({ true, true }, { closed, shows_after_redraw("  7 M.run") })
  end)

  t.it("stays in line with the text when the columns beside it change by a tab stop", function()
    n.api.nvim_set_option_value("tabstop", 2, { buf = 0 })
    n.command("redraw")

    n.api.nvim_set_option_value("signcolumn", "yes", { win = 0 })

    eq(true, shows_after_redraw("    7 M.run"))
  end)

  t.it("stays in line with the text when the columns beside it change", function()
    n.api.nvim_set_option_value("signcolumn", "yes:2", { win = 0 })

    eq(true, shows_after_redraw("      7 M.run"))
  end)

  t.it("follows an edit to a buffer that is not the current one", function()
    local buf = n.api.nvim_get_current_buf()
    n.command("vnew")

    n.api.nvim_buf_set_lines(buf, 2, 3, false, { "M.start = function(items)" })

    eq(true, shows_after_redraw("M.start"))
  end)

  t.it("indents a pinned line's tab as the window does, also after 'tabstop' changes", function()
    n.api.nvim_buf_set_lines(0, 3, 4, false, { "\tfor _, item in ipairs(items) do" })
    n.api.nvim_set_option_value("tabstop", 8, { buf = 0 })
    n.command("redraw")
    n.exec_lua("vim.wait(20)")
    local wide = screen.line(2)
    n.api.nvim_set_option_value("tabstop", 3, { buf = 0 })
    n.command("redraw")
    n.exec_lua("vim.wait(20)")

    eq(
      { "6         for _, item in ipairs(items) do", "6    for _, item in ipairs(items) do" },
      { wide, screen.line(2) }
    )
  end)

  t.it("drops the count of matches after :nohlsearch", function()
    n.api.nvim_buf_set_lines(0, 9, 10, false, { "      item:close()", "      item:finish()" })
    header.scroll_to(6, 11)
    n.fn.setreg("/", "item")
    n.command("set hlsearch")
    header.scroll_to(6, 11)
    local searching = header.shows("matches", 500)

    n.command("nohlsearch")

    eq({ true, false }, { searching, shows_after_redraw("matches") })
  end)
end)
