local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

local open_function_in_project = function()
  n.exec_lua(function()
    local root = vim.fn.tempname()
    vim.fn.mkdir(root .. "/coverage", "p")
    vim.fn.writefile({}, root .. "/.git")
    vim.fn.writefile(
      { "local M = {}", "function M.run()", "  prepare()", "  finish()", "end", "return M" },
      root .. "/main.lua"
    )
    vim.cmd.edit(root .. "/main.lua")
    vim.bo.filetype = "lua"
    vim.wo.scrolloff = 0
    vim.fn.winrestview({ topline = 3, lnum = 5 })
    vim.api.nvim_exec_autocmds("WinScrolled", {})
  end)
end

local watched_folders = function()
  return n.exec_lua(function()
    local count = 0
    vim.uv.walk(function(handle)
      if handle:get_type() == "fs_event" and handle:is_active() and vim.fn.isdirectory(handle:getpath()) == 1 then
        count = count + 1
      end
    end)
    return count
  end)
end

t.describe("sticky-context on exit", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("stops watching folders when Neovim starts to exit", function()
    open_function_in_project()
    t.retry(nil, 2000, function()
      t.neq(0, watched_folders())
    end)

    n.exec_lua(function()
      vim.api.nvim_exec_autocmds("VimLeavePre", {})
    end)

    t.eq(0, watched_folders())
  end)
end)
