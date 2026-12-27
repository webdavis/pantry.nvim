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

local scroll_to = function(top_line, cursor_line)
  n.fn.winrestview({ topline = top_line, lnum = cursor_line })
  n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])
end

local open_float = function(config, buf, enter)
  local place = { relative = "editor", row = 0, col = 0, width = 80, height = 22, zindex = 40 }
  return n.api.nvim_open_win(buf or 0, enter ~= false, vim.tbl_extend("force", place, config or {}))
end

t.describe("sticky-context header and floating windows", function()
  Helpers.new_child([[
    require("pantry.sticky-context").setup()
    vim.o.scrolloff = 0
  ]])

  t.before_each(function()
    n.api.nvim_buf_set_lines(0, 0, -1, false, SOURCE)
    n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
    n.api.nvim_set_option_value("number", true, { win = 0 })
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
    n.api.nvim_buf_set_lines(scratch, 0, -1, false, SOURCE)
    n.api.nvim_set_option_value("filetype", "lua", { buf = scratch })

    n.api.nvim_win_set_buf(0, scratch)
    scroll_to(5, 11)

    t.matches("5     if item.ready then", screen.line(1))
  end)
end)
