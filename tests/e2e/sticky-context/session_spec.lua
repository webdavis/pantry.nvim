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

local SEARCH_SOURCE = {
  "-- Needle",
  "local function run()",
  "  -- Needle Needle",
  "  prepare()",
  "  process()",
  "  finish()",
  "  notify()",
  "  return true -- Needle",
  "end",
  "-- Needle needle",
}

local move_to = function(line)
  n.fn.winrestview({ topline = 3, lnum = line })
  n.api.nvim_exec_autocmds("CursorMoved", {})
end

local header_text = function()
  return screen.line(1) .. "\n" .. screen.line(2)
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
    local before = header_text()

    n.fn.sign_unplace("dap_breakpoints")
    move_to(7)
    local after = header_text()

    expect_label(before, "1 breakpoint", true)
    expect_label(after, "breakpoint", false)
  end)

  t.it("hides the search label on a cursor move after search highlighting is cleared", function()
    Helpers.jumping().open("lua", SEARCH_SOURCE)
    n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })
    n.command("set hlsearch ignorecase smartcase")
    n.command([[execute "normal! /Needle\<CR>"]])
    move_to(7)
    local before = header_text()

    n.command("nohlsearch")
    move_to(8)
    local after = header_text()

    expect_label(before, "3 of 5 matches", true)
    expect_label(after, "matches", false)
  end)

  t.it("leaves the cached search position at the cursor after the header refreshes", function()
    Helpers.jumping().open("lua", SEARCH_SOURCE)
    n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })
    n.command("set hlsearch shortmess-=S")
    n.command([[execute "normal! /Needle\<CR>"]])
    move_to(7)
    local before = n.fn.searchcount({ maxcount = 0 })

    n.api.nvim_exec_autocmds("CursorMoved", {})
    local after = n.fn.searchcount({ recompute = 0 })

    t.eq(before, after)
  end)

  t.it("clears the search label in an inactive split after the cursor moves", function()
    Helpers.jumping().open("lua", SEARCH_SOURCE)
    n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })
    n.command("set hlsearch splitbelow")
    n.command([[execute "normal! /Needle\<CR>"]])
    n.command("split")
    move_to(7)
    n.command("wincmd k")
    move_to(7)
    n.command("wincmd j")
    local before = header_text()

    n.command("nohlsearch")
    move_to(8)
    local after = header_text()

    expect_label(before, "3 of 5 matches", true)
    expect_label(after, "3 of 5 matches", false)
  end)
end)
