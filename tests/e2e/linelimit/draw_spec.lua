local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()
local eq = t.eq

local show = function(lines, setup)
  n.exec_lua(setup or [[require("pantry.linelimit").setup()]])
  n.api.nvim_set_option_value("textwidth", 20, { buf = 0 })
  n.api.nvim_buf_set_lines(0, 0, -1, false, lines)
end

local fails = function(code, arg, pattern)
  t.matches(pattern, t.pcall_err(n.exec_lua, code, arg))
end

local virtual_text = function(col, position)
  local namespace = n.api.nvim_create_namespace("other plugin")
  local text = { { "VIRTUAL", "Error" } }
  n.api.nvim_buf_set_extmark(0, namespace, 0, col, { virt_text = text, virt_text_pos = position, priority = 100 })
end

t.describe("linelimit draw", function()
  Helpers.new_child()

  t.it("the mark appears only on lines near the limit", function()
    show({ "short", ("a"):rep(15) })
    eq(" ", screen.cell(1, 21))
    eq("│", screen.cell(2, 21))
  end)

  t.it("a line over the limit shows how many columns it is over", function()
    show({ ("a"):rep(25) })
    eq(("a"):rep(25) .. " +5", screen.line(1))
  end)

  t.it("a line over the limit gets no mark", function()
    show({ ("a"):rep(25) })
    eq("a", screen.cell(1, 21))
  end)

  t.it("a tab-indented line is measured in screen columns", function()
    show({ "\t\taaa", "\t\t\taaa" })
    eq("│", screen.cell(1, 21))
    eq(" +7", screen.line(2):sub(-3))
  end)

  t.it("a tab is as wide as 'vartabstop' makes it", function()
    show({ "\t" .. ("a"):rep(8) })
    n.api.nvim_set_option_value("vartabstop", "15,4", { buf = 0 })
    eq(" +3", screen.line(1):sub(-3))
  end)

  t.it("the mark follows a horizontal scroll", function()
    show({ ("a"):rep(15) .. "b", ("a"):rep(80) })
    n.api.nvim_set_option_value("wrap", false, { win = 0 })
    n.command("normal! 5zl")
    eq("│", screen.cell(1, 16))
  end)

  t.it("pantry.setup turns the module on", function()
    show({ ("a"):rep(15) }, [[require("pantry").setup({ linelimit = {} })]])
    eq("│", screen.cell(1, 21))
  end)

  t.it("a redraw before startup loads the file draws nothing and raises nothing", function()
    local result = vim
      .system({
        vim.v.progpath,
        "--clean",
        "--headless",
        "--cmd",
        "set rtp^=. textwidth=20 | lua require('pantry.linelimit').setup(); vim.cmd.redraw()",
        "tests/e2e/linelimit/draw_spec.lua",
        "+qa!",
      })
      :wait(10000)
    eq({ 0, "" }, { result.code, result.stderr })
  end)

  t.it("the mark never covers text that inline virtual text pushes past the limit", function()
    show({ ("a"):rep(15) })
    virtual_text(3, "inline")
    eq(("a"):rep(3) .. "VIRTUAL" .. ("a"):rep(12), screen.line(1))
  end)

  t.it("the mark never cuts through the end-of-line text of another plugin", function()
    show({ ("a"):rep(15) })
    for _, priority in ipairs({ 1, 4096 }) do
      n.api.nvim_buf_clear_namespace(0, n.api.nvim_create_namespace("other"), 0, -1)
      n.api.nvim_buf_set_extmark(0, n.api.nvim_create_namespace("other"), 0, 0, {
        virt_text = { { "written by someone" } },
        virt_text_pos = "eol",
        priority = priority,
      })

      eq(("a"):rep(15) .. " written by someone", screen.line(1))
    end
  end)

  t.it("the count comes right after the line, before the virtual text of another plugin", function()
    show({ ("a"):rep(25) })
    virtual_text(0, "eol")
    eq(("a"):rep(25) .. " +5 VIRTUAL", screen.line(1))
  end)

  t.it("the count shows only when the line leaves room for all of it", function()
    show({ ("a"):rep(30) })
    n.api.nvim_set_option_value("columns", 34, {})
    eq(("a"):rep(30) .. " +10", screen.line(1))
    n.api.nvim_set_option_value("columns", 33, {})
    eq(("a"):rep(30), screen.line(1))
  end)

  t.it("the count shows after a line that concealed text makes shorter on the screen", function()
    show({ ("a"):rep(33) })
    n.api.nvim_set_option_value("columns", 33, {})
    n.api.nvim_set_option_value("conceallevel", 2, { win = 0 })
    n.api.nvim_set_option_value("concealcursor", "n", { win = 0 })
    n.fn.matchadd("Conceal", "a\\{10}$")
    eq(("a"):rep(23) .. " +13", screen.line(1))
  end)

  t.it("near sets how close a line must be to get the mark", function()
    show({ ("a"):rep(15) }, [[require("pantry.linelimit").setup({ near = 3 })]])
    eq(" ", screen.cell(1, 21))
  end)

  t.it("disable() stops drawing and enable() starts again", function()
    show({ ("a"):rep(15) })
    n.exec_lua([[require("pantry.linelimit").disable()]])
    eq(" ", screen.cell(1, 21))
    n.exec_lua([[require("pantry.linelimit").enable()]])
    eq("│", screen.cell(1, 21))
  end)

  t.it("enabled = false leaves drawing off", function()
    show({ ("a"):rep(15) }, [[require("pantry.linelimit").setup({ enabled = false })]])
    eq(" ", screen.cell(1, 21))
  end)

  t.it("a colorscheme can set its own highlights", function()
    n.exec_lua([[vim.api.nvim_set_hl(0, "PantryLineLimit", { fg = "#ff0000" })]])
    show({ ("a"):rep(15) })
    eq(0xff0000, n.api.nvim_get_hl(0, { name = "PantryLineLimit" }).fg)
    eq(true, n.api.nvim_get_hl(0, { name = "PantryLineLimitOver" }).link ~= nil)
  end)

  t.it("each setup starts from the defaults, and is_enabled() says whether it draws", function()
    show({ ("a"):rep(15) }, [[require("pantry.linelimit").setup({ near = 2 })]])
    n.exec_lua([[require("pantry.linelimit").setup()]])
    eq("│", screen.cell(1, 21))
    eq(true, n.exec_lua([[return require("pantry.linelimit").is_enabled()]]))
    n.exec_lua([[require("pantry.linelimit").disable()]])
    eq(false, n.exec_lua([[return require("pantry.linelimit").is_enabled()]]))
  end)

  t.it("setup() names an option of the wrong type and draws nothing", function()
    local bad = function(opts, pattern)
      fails("require('pantry.linelimit').setup(...)", opts, pattern)
    end
    bad({ near = "soon" }, "pantry%.linelimit%.near: expected a whole number, 0 or more, got soon")
    bad({ near = -1 }, "pantry%.linelimit%.near: expected a whole number, 0 or more, got %-1")
    bad({ filetypes = { lua = "120" } }, "pantry%.linelimit%.filetypes%.lua: expected a whole number above 0, got 120")
    bad({ filetypes = { 80 } }, "pantry%.linelimit%.filetypes: expected filetype names")
    bad({ skip = { 1 } }, "pantry%.linelimit%.skip: expected a list of filetypes")
    bad({ enabled = "yes" }, "pantry%.linelimit%.enabled: expected boolean, got string")
    eq(false, n.exec_lua([[return require("pantry.linelimit").is_enabled()]]))
  end)
end)
