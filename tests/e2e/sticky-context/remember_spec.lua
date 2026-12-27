local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

local start = function(state, opts)
  n.clear({ args = { "-u", "scripts/minimal_init.lua" }, env = { XDG_STATE_HOME = state } })
  n.exec_lua([[require("pantry.sticky-context").setup(...)]], opts)
end

local pinned_count = function()
  return n.exec_lua([[
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.w[win].pantry_sticky_context then
        local source = {}
        for _, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
          source[line] = true
        end
        local pinned = 0
        for _, line in ipairs(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)) do
          pinned = pinned + (source[(line:gsub("^%s*%d+ ", "", 1))] and 1 or 0)
        end
        return pinned
      end
    end
    return 0
  ]])
end

local open_deep_file = function(path)
  n.command("edit " .. path)
  n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })
  n.fn.winrestview({ topline = 6, lnum = 10 })
  n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])
end

t.describe("sticky-context remember", function()
  local state, path

  t.before_each(function()
    state = vim.fn.tempname()
    path = vim.fn.tempname() .. ".lua"
    vim.fn.writefile({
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
    }, path)
  end)

  t.it("remember = true keeps the height of a file for the next session", function()
    start(state, { remember = true })
    open_deep_file(path)
    Helpers.type_keys("<M-->", "<M-->")

    start(state, { remember = true })
    open_deep_file(path)

    eq(2, pinned_count())
  end)

  t.it("changing the view does not write a remembered height", function()
    start(state, { remember = true })
    open_deep_file(path)
    local saved = n.fn.stdpath("state") .. "/pantry/sticky-context.json"

    Helpers.type_keys("<M-+>")

    eq(0, vim.fn.filereadable(saved))
  end)

  t.it("forgets the height by default", function()
    start(state, {})
    open_deep_file(path)
    Helpers.type_keys("<M-->", "<M-->")

    start(state, {})
    open_deep_file(path)

    eq(3, pinned_count())
  end)
end)
