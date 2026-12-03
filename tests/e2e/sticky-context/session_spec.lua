local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local screen = Helpers.screen()

local SOURCE = {
  "local function run()",
  "  prepare()",
  "  process()",
  "  finish()",
  "  notify()",
  "  close()",
  "  return true",
  "end",
}

local move_to = function(line)
  n.fn.winrestview({ topline = 4, lnum = line })
  n.api.nvim_exec_autocmds("CursorMoved", {})
end

local expect_label = function(pinned, label, present)
  t.matches("local function run%(%)", pinned)
  t.eq(present, pinned:find(label, 1, true) ~= nil)
end

t.describe("sticky-context session facts in the header", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("refreshes the breakpoint label on a cursor move after the sign is removed", function()
    Helpers.jumping().open("lua", SOURCE)
    n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })
    n.fn.sign_define("TestBreakpoint", { text = "B" })
    n.fn.sign_place(1, "dap_breakpoints", "TestBreakpoint", "", { lnum = 4 })
    n.fn.sign_place(1, "other_signs", "TestBreakpoint", "", { lnum = 5 })
    move_to(6)
    local before = screen.line(1)

    n.fn.sign_unplace("dap_breakpoints")
    move_to(7)
    local after = screen.line(1)

    expect_label(before, "1 breakpoint", true)
    expect_label(after, "breakpoint", false)
  end)
end)
