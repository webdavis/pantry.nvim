local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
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
      if vim.api.nvim_win_get_config(win).relative == "win" then
        return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
      end
    end
    return {}
  ]])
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
end)
