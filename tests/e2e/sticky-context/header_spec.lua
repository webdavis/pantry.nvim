local t = require("test.testutil")
local Helpers = require("tests.helpers")
local Screen = require("test.functional.ui.screen")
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

local rgb_screen = function(colours)
  local background = 0x202020
  n.api.nvim_set_hl(0, "PantryStickyContext", { bg = background })
  local rgb = Screen.new(80, 24, { rgb = true }, n.get_session())
  rgb:set_default_attr_ids(vim.tbl_map(function(foreground)
    return { foreground = foreground, background = background }
  end, colours))
  return rgb
end

t.describe("sticky-context header", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("shows the blocks that scrolled off above the cursor, and no facts without a free row", function()
    open_source()

    scroll_to(6, 10)

    eq({
      "  7 M.run = function(items)",
      "  6   for _, item in ipairs(items) do",
      "  5     if item.ready then",
      "    " .. ("▼"):rep(76),
    }, header_lines())
  end)

  t.it("leaves a block just under the teeth to the window when there are no facts", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, {
      "for i = 1, 3 do",
      "  local a = i",
      "  local b = a",
      "  if b > 1 then",
      "    print(1)",
      "    print(2)",
      "    print(3)",
      "    print(4)",
      "  end",
      "end",
    })
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })

    scroll_to(2, 8)

    eq({ "for i = 1, 3 do", ("▼"):rep(80) }, header_lines())
  end)

  t.it("puts the facts on their own row between the pinned lines and the teeth when there is room", function()
    open_source()

    scroll_to(6, 11)

    eq({
      "  8 M.run = function(items)",
      "  7   for _, item in ipairs(items) do",
      "  6     if item.ready then",
      "    run: 11 lines" .. (" "):rep(63),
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

  t.it("disabling leaves no colour group of the jar behind", function()
    n.exec_lua([[vim.api.nvim_set_hl(0, "Normal", { fg = 0xcad3f5, bg = 0x24273a })]])
    n.exec_lua([[require("pantry.sticky-context").setup()]])
    open_source()
    scroll_to(6, 11)

    n.exec_lua([[require("pantry.sticky-context").disable()]])

    local left = n.exec_lua([[
      local left = {}
      for name, definition in pairs(vim.api.nvim_get_hl(0, {})) do
        if name:find("^PantryStickyContext") and next(definition) then
          left[#left + 1] = name
        end
      end
      table.sort(left)
      return left
    ]])
    eq({}, left)
  end)

  t.it("takes the header away when the cursor leaves every block", function()
    open_source()
    scroll_to(6, 10)

    scroll_to(12, 13)

    eq({}, header_lines())
  end)

  t.it("shows the header in a language that has only folding rules", function()
    open_source()
    n.api.nvim_buf_set_lines(0, 0, -1, false, {
      "function run() {",
      "  for (;;) {",
      "    log(",
      "      go(),",
      "      rest(),",
      "      stop(),",
      "      label()",
      "    );",
      "  }",
      "}",
    })
    n.api.nvim_set_option_value("filetype", "php_only", { buf = 0 })

    scroll_to(3, 7)

    eq({ "  6 function run() {", "  5   for (;;) {", "    " .. ("▼"):rep(76) }, header_lines())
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
    local rgb = rgb_screen({ 0xff8800 })
    n.api.nvim_set_hl(0, "PantryStickyContextNumber", { fg = 0xff8800 })
    open_source()

    scroll_to(6, 10)

    rgb:expect({ any = "{1:7}" })
  end)

  t.it("colours the number of the line that opens focus's lit block", function()
    local rgb = rgb_screen({ 0xff8800, 0x00cc66 })
    n.api.nvim_set_hl(0, "PantryStickyContextNumber", { fg = 0xff8800 })
    n.api.nvim_set_hl(0, "PantryStickyContextLit", { fg = 0x00cc66 })
    n.exec_lua([[require("pantry.focus").setup({ enabled = true })]])
    open_source()

    scroll_to(6, 10)

    rgb:expect({ any = "{2:5}" })
  end)

  t.it("moves the lit colour when focus widens its block", function()
    local rgb = rgb_screen({ 0xff8800, 0x00cc66 })
    n.api.nvim_set_hl(0, "PantryStickyContextNumber", { fg = 0xff8800 })
    n.api.nvim_set_hl(0, "PantryStickyContextLit", { fg = 0x00cc66 })
    n.exec_lua([[require("pantry.focus").setup({ enabled = true })]])
    open_source()
    scroll_to(6, 10)

    Helpers.type_keys("<M-o>", "<M-o>", "<M-o>")

    rgb:expect({ any = "{2:6}" })
  end)

  t.it("colours each pinned line as the file colours it", function()
    local rgb = rgb_screen({ 0xff8800, 0x55aaee })
    n.api.nvim_set_hl(0, "@keyword.function.lua", { fg = 0xff8800 })
    n.api.nvim_set_hl(0, "@keyword.repeat.lua", { fg = 0x55aaee })
    open_source()

    scroll_to(6, 10)

    rgb:expect({ any = "{1:function}.-{2:for}" })
  end)

  t.it("colours the teeth from the first teeth colour to the last", function()
    local rgb = rgb_screen({ 0x0000ff, 0xff8000 })
    n.api.nvim_set_hl(0, "PantryStickyContextTeethStart", { fg = 0x0000ff })
    n.api.nvim_set_hl(0, "PantryStickyContextTeethMiddle", { fg = 0x800080 })
    n.api.nvim_set_hl(0, "PantryStickyContextTeethEnd", { fg = 0xff8000 })
    open_source()

    scroll_to(6, 10)

    rgb:expect({ any = "{1:▼}.-{2:▼}" })
  end)

  t.it("derives the header and fact band backgrounds again when the colourscheme or background changes", function()
    local backgrounds = function()
      local header = n.api.nvim_get_hl(0, { name = "PantryStickyContext", link = false })
      local band = n.api.nvim_get_hl(0, { name = "PantryStickyContextFacts", link = false })
      return { header.bg, band.bg }
    end

    n.exec_lua([[
      vim.o.background = "dark"
      vim.api.nvim_set_hl(0, "Normal", { fg = 0xcad3f5, bg = 0x24273a })
      vim.api.nvim_exec_autocmds("ColorScheme", {})
    ]])
    local dark = backgrounds()
    local expected_light = n.exec_lua([[
      vim.o.background = "light"
      local shade = require("pantry.sticky-context.present.shade")
      local header = shade.header(vim.api.nvim_get_hl(0, { name = "Normal" }).bg, true)
      return { header, shade.band(header, true) }
    ]])
    local light = backgrounds()

    eq({ { 0x19191b, 0x252528 }, expected_light }, { dark, light })
  end)

  t.it("keeps the header and fact band apart from the text without true colour", function()
    local layers = {}
    for _, scheme in ipairs({ "habamax", "default" }) do
      layers[scheme] = n.exec_lua(
        [[
        vim.o.termguicolors = false
        vim.cmd.colorscheme(...)
        local of = function(name)
          return vim.api.nvim_get_hl(0, { name = name, link = false }).ctermbg or "none"
        end
        return { of("Normal"), of("PantryStickyContext"), of("PantryStickyContextFacts") }
      ]],
        scheme
      )
    end

    for scheme, layer in pairs(layers) do
      local text, header, band = unpack(layer)
      eq(true, header ~= "none" and band ~= "none", scheme .. " has a header and a band")
      eq(true, header ~= text and band ~= header and band ~= text, scheme .. " keeps the three apart")
    end
  end)

  t.it("lifts a pinned line's colour that would read under 3 to 1 on the header", function()
    n.exec_lua([[
      vim.api.nvim_set_hl(0, "Normal", { fg = 0xcad3f5, bg = 0x24273a })
      vim.api.nvim_set_hl(0, "@keyword.function.lua", { fg = 0x202024 })
      vim.api.nvim_set_hl(0, "@keyword.lua", { fg = 0x202024 })
      vim.api.nvim_exec_autocmds("ColorScheme", {})
    ]])
    open_source()

    scroll_to(6, 11)

    local lowest = n.exec_lua([[
      local shade = require("pantry.sticky-context.present.shade")
      local lowest = math.huge
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.w[win].pantry_sticky_context then
          local bg = vim.api.nvim_get_hl(0, { name = "PantryStickyContext", link = false }).bg
          local marks = vim.api.nvim_buf_get_extmarks(vim.api.nvim_win_get_buf(win), -1, 0, -1, { details = true })
          for _, mark in ipairs(marks) do
            local fg = mark[4].hl_group and vim.api.nvim_get_hl(0, { name = mark[4].hl_group, link = false }).fg
            if fg and not mark[4].hl_group:find("Teeth") and not mark[4].hl_group:find("Tooth") then
              lowest = math.min(lowest, shade.contrast(fg, bg))
            end
          end
        end
      end
      return lowest
    ]])

    eq(true, lowest >= 3)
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
    local rgb = rgb_screen({ 0x0000ff, 0x808080 })
    n.api.nvim_set_hl(0, "PantryStickyContextTeethStart", { fg = 0x0000ff })
    n.api.nvim_set_hl(0, "PantryStickyContextTeethInactive", { fg = 0x808080 })
    open_source()
    scroll_to(6, 10)

    n.command("vsplit")

    rgb:expect({ any = "{1:▼[^}]*}.-{2:▼[^}]*}" })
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

  t.it("setup() names a limit of the wrong type", function()
    n.exec_lua([[require("pantry.sticky-context").disable()]])

    local message =
      t.pcall_err(n.exec_lua, [[require("pantry.sticky-context").setup({ limits = { nesting = "deep" } })]])

    t.matches("pantry.sticky%-context.limits.nesting", message)
  end)

  t.it("rejects a misspelled limit without replacing the live setup", function()
    open_source()
    scroll_to(6, 10)

    local message =
      t.pcall_err(n.exec_lua, [[require("pantry.sticky-context").setup({ enabled = false, limits = { nestng = 5 } })]])

    t.matches("pantry.sticky%-context.limits.nestng", message)
    eq("7 M.run = function(items)", screen.line(1))
  end)

  t.it("shows the list position, key count and jq path in JSON", function()
    local json = {
      "{",
      '  "servers": [',
      "    {",
      '      "name": "a",',
      '      "port": 80,',
      '      "tls": {',
      '        "on": true',
      "      }",
      "    }",
      "  ]",
      "}",
    }
    n.api.nvim_buf_set_lines(0, 0, -1, false, json)
    n.api.nvim_set_option_value("filetype", "json", { buf = 0 })
    n.api.nvim_set_option_value("number", true, { win = 0 })
    n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })

    scroll_to(3, 6)

    eq('4   "servers": [', screen.line(1))
    t.matches("item 1 of 1 · 3 keys · %.servers%[0%]", screen.line(2))
  end)

  t.it("shows more facts as the window widens", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, {
      "{",
      '  "servers": [',
      "    {",
      '      "name": "a",',
      '      "port": 80,',
      '      "tls": {',
      '        "on": true',
      "      }",
      "    }",
      "  ]",
      "}",
    })
    n.api.nvim_set_option_value("filetype", "json", { buf = 0 })
    n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })
    n.command("vsplit")
    n.api.nvim_win_set_width(0, 26)
    scroll_to(3, 6)
    local narrow = table.concat(header_lines(), "\n")

    n.api.nvim_win_set_width(0, 60)
    local wide = table.concat(header_lines(), "\n")

    t.matches("item 1 of 1 · 3 keys", narrow)
    eq(nil, narrow:find(".servers", 1, true))
    t.matches("item 1 of 1 · 3 keys · %.servers%[0%]", wide)
  end)

  t.it("puts the facts on a row under the line at height one", function()
    n.exec_lua([[require("pantry.sticky-context").setup({ height = 1 })]])
    open_source()
    n.command("vsplit")
    n.api.nvim_win_set_width(0, 32)

    scroll_to(6, 10)

    t.matches("^7 M%.run = function%(items%)%s+│", screen.line(1))
    t.matches("^run: 11 lines%s+│", screen.line(2))
  end)

  t.it("colours a fact that is trouble", function()
    local rgb = rgb_screen({ 0xff8800, 0xee3344 })
    n.api.nvim_set_hl(0, "PantryStickyContextNumber", { fg = 0xff8800 })
    n.api.nvim_set_hl(0, "PantryStickyContextFactError", { fg = 0xee3344 })
    open_source()
    n.exec_lua([[
      local namespace = vim.api.nvim_create_namespace("test")
      vim.diagnostic.set(namespace, 0, { { lnum = 8, col = 0, message = "bad", severity = vim.diagnostic.severity.ERROR } })
    ]])

    scroll_to(6, 10)

    rgb:expect({ any = "{2:1 error}" })
  end)

  t.it("updates the visible diagnostic count without cursor movement", function()
    open_source()
    scroll_to(6, 10)
    eq("7 M.run = function(items)", screen.line(1))

    n.exec_lua([[
      local namespace = vim.api.nvim_create_namespace("test")
      vim.diagnostic.set(namespace, 0, { { lnum = 8, col = 0, message = "bad", severity = vim.diagnostic.severity.ERROR } })
    ]])

    eq("7 M.run = function(items)  1 error", screen.line(1))
  end)

  t.it("clears the visible diagnostic count on reset without cursor movement", function()
    open_source()
    scroll_to(6, 10)
    local namespace = n.exec_lua([[
      local namespace = vim.api.nvim_create_namespace("test")
      vim.diagnostic.set(namespace, 0, { { lnum = 8, col = 0, message = "bad", severity = vim.diagnostic.severity.ERROR } })
      return namespace
    ]])
    eq("7 M.run = function(items)  1 error", screen.line(1))

    n.exec_lua([[vim.diagnostic.reset(..., vim.api.nvim_get_current_buf())]], namespace)

    eq("7 M.run = function(items)", screen.line(1))
  end)

  t.it("ignores a disabled namespace when diagnostics change without cursor movement", function()
    open_source()
    scroll_to(6, 10)
    n.exec_lua([[
      local hidden = vim.api.nvim_create_namespace("hidden")
      vim.diagnostic.set(hidden, 0, { { lnum = 8, col = 0, message = "bad", severity = vim.diagnostic.severity.ERROR } })
      vim.diagnostic.enable(false, { bufnr = 0, ns_id = hidden })
    ]])

    n.exec_lua([[
      local visible = vim.api.nvim_create_namespace("visible")
      vim.diagnostic.set(visible, 0, { { lnum = 8, col = 0, message = "bad", severity = vim.diagnostic.severity.WARN } })
    ]])

    eq("7 M.run = function(items)  1 warning", screen.line(1))
  end)

  t.it("takes the header away when a diagnostic change finds the cursor outside every block", function()
    open_source()
    scroll_to(6, 10)

    n.exec_lua([[
      vim.fn.winrestview({ topline = 12, lnum = 13 })
      local namespace = vim.api.nvim_create_namespace("test")
      vim.diagnostic.set(namespace, 0, { { lnum = 12, col = 0, message = "bad", severity = vim.diagnostic.severity.ERROR } })
    ]])

    eq("", n.api.nvim_get_vvar("errmsg"))
    eq({}, header_lines())
  end)

  t.it("shows facts for the pinned function when two functions open on one line", function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, {
      "local a = function() end; local b = function()",
      "  local one = 1",
      "  local two = 2",
      "  return one + two",
      "end",
    })
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })

    scroll_to(2, 5)

    t.matches("b: 5 lines", table.concat(header_lines(), "\n"))
  end)
end)
