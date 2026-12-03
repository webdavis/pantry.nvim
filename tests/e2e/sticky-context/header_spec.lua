local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local SOURCE = {
  "local M = {}",
  "",
  "M.run = function(items)",
  "  for _, item in ipairs(items) do",
  "    if item.ready then",
  "      item:go()",
  "      item:rest()",
  "      item:stop()",
  "      item:log()",
  "      item:close()",
  "    end",
  "  end",
  "end",
  "",
  "return M",
}

local open_source = function()
  n.api.nvim_buf_set_lines(0, 0, -1, false, SOURCE)
  n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
  n.api.nvim_set_option_value("number", true, { win = 0 })
  n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })
end

local scroll_to = function(top_line, cursor_line)
  n.fn.winrestview({ topline = top_line, lnum = cursor_line })
  n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])
end

local header_lines = function()
  return n.exec_lua([[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.w[win].pantry_sticky_context then
        return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
      end
    end
    return {}
  ]])
end

local header_colours = function()
  return n.exec_lua([[
    local colours = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.w[win].pantry_sticky_context then
        local buf = vim.api.nvim_win_get_buf(win)
        for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(buf, -1, 0, -1, { details = true })) do
          local text = vim.api.nvim_buf_get_text(buf, mark[2], mark[3], mark[4].end_row, mark[4].end_col, {})[1]
          colours[#colours + 1] = ("%d %s %s"):format(mark[2] + 1, mark[4].hl_group, text)
        end
      end
    end
    return colours
  ]])
end

local has = function(colours, wanted)
  return vim.tbl_contains(colours, wanted)
end

t.describe("sticky-context header", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("shows the blocks that scrolled off above the cursor", function()
    open_source()

    scroll_to(6, 10)

    eq({
      "  7 M.run = function(items)",
      "  6   for _, item in ipairs(items) do",
      "  5     if item.ready then",
      "    " .. ("▼"):rep(76),
    }, header_lines())
  end)

  t.it("disable() takes the header away", function()
    open_source()
    scroll_to(6, 10)

    n.exec_lua([[require("pantry.sticky-context").disable()]])

    eq({}, header_lines())
    eq(false, n.exec_lua([[return require("pantry.sticky-context").is_enabled()]]))
  end)

  t.it("disabling removes the autocmd group", function()
    local id = n.api.nvim_get_autocmds({ group = "pantry.sticky-context" })[1].group

    n.exec_lua([[require("pantry.sticky-context").disable()]])

    t.matches("Invalid 'group'", t.pcall_err(n.api.nvim_get_autocmds, { group = id }))
  end)

  t.it("disabling clears only highlights still owned by the jar", function()
    open_source()
    scroll_to(6, 10)
    n.api.nvim_set_hl(0, "PantryStickyContextNumber", { fg = 0xff8800 })

    n.exec_lua([[require("pantry.sticky-context").disable()]])

    eq({ fg = 0xff8800 }, n.api.nvim_get_hl(0, { name = "PantryStickyContextNumber" }))
    eq({}, n.api.nvim_get_hl(0, { name = "PantryStickyContext", create = false }))
    eq({}, n.api.nvim_get_hl(0, { name = "PantryStickyContextTooth1", create = false }))
  end)

  t.it("takes the header away when the cursor leaves every block", function()
    open_source()
    scroll_to(6, 10)

    scroll_to(12, 13)

    eq({}, header_lines())
  end)

  t.it("shows the header in a language that has only folding rules", function()
    open_source()
    n.api.nvim_buf_set_lines(
      0,
      0,
      -1,
      false,
      { "void run() {", "  for (;;) {", "    go();", "    rest();", "    stop();", "    log();", "  }", "}" }
    )
    n.api.nvim_set_option_value("filetype", "c", { buf = 0 })

    scroll_to(3, 6)

    eq({ "  5 void run() {", "  4   for (;;) {", "    " .. ("▼"):rep(76) }, header_lines())
  end)

  t.it("shows no header in a buffer without a parser", function()
    open_source()
    n.api.nvim_set_option_value("filetype", "text", { buf = 0 })

    scroll_to(6, 10)

    eq({}, header_lines())
  end)

  t.it("setup() names a height of the wrong type and shows nothing", function()
    open_source()
    n.exec_lua([[require("pantry.sticky-context").disable()]])

    local message = t.pcall_err(n.exec_lua, [[require("pantry.sticky-context").setup({ height = "tall" })]])
    scroll_to(6, 10)

    t.matches("pantry.sticky%-context.height", message)
    eq({}, header_lines())
  end)

  t.it("colours each number", function()
    open_source()

    scroll_to(6, 10)

    eq(true, has(header_colours(), "1 PantryStickyContextNumber 7"))
  end)

  t.it("colours each pinned line as the file colours it", function()
    open_source()

    scroll_to(6, 10)

    local colours = header_colours()
    eq(true, has(colours, "1 @keyword.function.lua function"))
    eq(true, has(colours, "2 @keyword.repeat.lua for"))
  end)

  t.it("colours the teeth from the first teeth colour to the last", function()
    n.api.nvim_set_hl(0, "PantryStickyContextTeethStart", { fg = 0x0000ff })
    n.api.nvim_set_hl(0, "PantryStickyContextTeethMiddle", { fg = 0x800080 })
    n.api.nvim_set_hl(0, "PantryStickyContextTeethEnd", { fg = 0xff8000 })
    open_source()

    scroll_to(6, 10)

    local teeth = n.exec_lua([[
      local colours = {}
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.w[win].pantry_sticky_context then
          local buf = vim.api.nvim_win_get_buf(win)
          local last = vim.api.nvim_buf_line_count(buf) - 1
          for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(buf, -1, { last, 4 }, { last, -1 }, { details = true })) do
            colours[#colours + 1] = vim.api.nvim_get_hl(0, { name = mark[4].hl_group }).fg
          end
        end
      end
      return colours
    ]])
    eq({ 76, 0x0000ff, 0xff8000 }, { #teeth, teeth[1], teeth[#teeth] })
  end)

  t.it("draws the header over the top rows of the window, above the cursor line", function()
    open_source()

    scroll_to(6, 10)

    eq({
      "7 M.run = function(items)",
      "6   for _, item in ipairs(items) do",
      "5     if item.ready then",
      ("▼"):rep(76),
      "10       item:close()",
    }, { screen.line(1), screen.line(2), screen.line(3), screen.line(4), screen.line(5) })
  end)

  t.it("keeps the top-level key of a JSON file when levels are left out", function()
    n.exec_lua([[require("pantry.sticky-context").setup({ height = 2 })]])
    n.api.nvim_buf_set_lines(0, 0, -1, false, {
      "{",
      '  "servers": {',
      '    "main": {',
      '      "tls": {',
      '        "on": true,',
      '        "port": 443,',
      '        "name": "a",',
      '        "kind": "b"',
      "      }",
      "    }",
      "  }",
      "}",
    })
    n.api.nvim_set_option_value("filetype", "json", { buf = 0 })
    n.api.nvim_set_option_value("number", true, { win = 0 })
    n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })

    scroll_to(5, 8)

    eq({ '  6   "servers": {', '  4       "tls": {', " +1 " .. ("▼"):rep(76) }, header_lines())
  end)

  t.it("draws in an already visible inactive split on setup", function()
    n.exec_lua([[require("pantry.sticky-context").disable()]])
    open_source()
    scroll_to(6, 10)
    local other = n.api.nvim_get_current_win()
    n.command("vsplit")
    local pos = n.fn.win_screenpos(other)

    n.exec_lua([[require("pantry.sticky-context").setup()]])

    eq("M", screen.cell(pos[1], pos[2] + 4))
  end)

  t.it("extends the separator when an inactive split grows", function()
    open_source()
    scroll_to(6, 10)
    local other = n.api.nvim_get_current_win()
    n.command("vsplit")
    n.command("redraw")

    n.api.nvim_win_set_width(other, 55)

    local pos = n.fn.win_screenpos(other)
    eq("▼", screen.cell(pos[1] + 3, pos[2] + 54))
  end)

  t.it("keeps all pins and the separator on their own rows in a narrow split", function()
    open_source()
    n.command("vsplit")
    n.command("vertical resize 18")
    local pos = n.fn.win_screenpos(0)

    scroll_to(6, 10)

    eq("▼", screen.cell(pos[1] + 3, pos[2] + 4))
  end)

  t.it("greys the teeth of a split that is not the current one", function()
    open_source()
    scroll_to(6, 10)
    local first = n.api.nvim_get_current_win()

    n.command("vsplit")

    local groups = n.exec_lua(
      [[
      local first = ...
      local groups = {}
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        local config = vim.api.nvim_win_get_config(win)
        if vim.w[win].pantry_sticky_context then
          local buf = vim.api.nvim_win_get_buf(win)
          local last = vim.api.nvim_buf_line_count(buf) - 1
          local mark = vim.api.nvim_buf_get_extmarks(buf, -1, { last, 4 }, { last, -1 }, { details = true })[1]
          groups[config.win == first and "other" or "current"] = mark[4].hl_group
        end
      end
      return groups
    ]],
      first
    )
    eq({ current = "PantryStickyContextTooth1", other = "PantryStickyContextTeethInactive" }, groups)
  end)

  t.it("takes the header away with its window", function()
    open_source()
    scroll_to(6, 10)
    n.command("vsplit")
    scroll_to(6, 10)

    n.command("close")

    eq(
      1,
      n.exec_lua([[
      local headers = 0
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.w[win].pantry_sticky_context then
          headers = headers + 1
        end
      end
      return headers
    ]])
    )
  end)

  t.it("counts a closed fold between a pinned line and the cursor as one line", function()
    open_source()
    n.command("7,9fold")

    scroll_to(5, 10)

    eq("  3     if item.ready then", header_lines()[2])
  end)

  t.it("leaves the cursor row visible below the header when a fold is closed", function()
    open_source()
    n.command("7,9fold")

    scroll_to(6, 10)

    eq("10       item:close()", screen.line(3))
  end)

  t.it("follows the text when the window scrolls sideways", function()
    open_source()
    n.api.nvim_set_option_value("wrap", false, { win = 0 })
    scroll_to(6, 10)

    n.fn.winrestview({ leftcol = 4, col = 8 })
    n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])

    eq({ "  7 n = function(items)", "  6 r _, item in ipairs(items) do" }, { header_lines()[1], header_lines()[2] })
  end)

  t.it("uses the source window's display columns when scrolling through a tab", function()
    open_source()
    n.api.nvim_buf_set_lines(0, 3, 4, false, { "\tfor _, item in ipairs(items) do" })
    n.api.nvim_set_option_value("tabstop", 8, { buf = 0 })
    n.api.nvim_set_option_value("wrap", false, { win = 0 })
    scroll_to(6, 10)

    n.fn.winrestview({ leftcol = 4, col = 8 })
    n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])

    eq("6     for _, item in ipairs(items) do", screen.line(2))
  end)

  t.it("a click on a pinned line goes to that line", function()
    n.api.nvim_set_option_value("mouse", "a", {})
    open_source()
    scroll_to(6, 10)

    n.api.nvim_input_mouse("left", "press", "", 0, 1, 10)
    n.api.nvim_input_mouse("left", "release", "", 0, 1, 10)

    eq(4, n.api.nvim_win_get_cursor(0)[1])
  end)

  t.it("a click elsewhere keeps its usual meaning", function()
    n.api.nvim_set_option_value("mouse", "a", {})
    open_source()
    scroll_to(6, 10)

    n.api.nvim_input_mouse("left", "press", "", 0, 6, 10)

    eq(12, n.api.nvim_win_get_cursor(0)[1])
  end)
end)
