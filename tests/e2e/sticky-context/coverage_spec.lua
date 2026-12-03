local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

local ROOT_SETUP = [[
  local root = vim.fn.tempname()
  vim.fn.mkdir(root .. "/coverage", "p")
  vim.fn.writefile({}, root .. "/.git")
  vim.fn.writefile({
    "local M = {}",
    "function M.run()",
    "  prepare()",
    "  process()",
    "  finish()",
    "  notify()",
    "  close()",
    "end",
    "return M",
  }, root .. "/main.lua")
  vim.fn.writefile({ "SF:main.lua", "DA:2,1", "DA:3,1", "DA:4,0", "DA:5,0", "end_of_record" },
    root .. "/coverage/lcov.info")
  vim.cmd.edit(root .. "/main.lua")
  vim.bo.filetype = "lua"
  vim.wo.scrolloff = 0
  vim.fn.winrestview({ topline = 4, lnum = 7 })
  vim.api.nvim_exec_autocmds("WinScrolled", {})
  return root
]]

local expect_header = function(label)
  n.exec_lua(
    [[
    local label = ...
    local header = ""
    local ready = vim.wait(2000, function()
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.w[win].pantry_sticky_context then
          local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
          header = table.concat(lines, "\n")
          if header:find(label, 1, true) then
            return true
          end
        end
      end
      return false
    end)
    assert(ready, ("expected %q in header, got %q"):format(label, header))
  ]],
    label
  )
end

t.describe("sticky-context coverage in the header", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("refreshes the function after a report is replaced without moving the cursor", function()
    local root = n.exec_lua(ROOT_SETUP)
    expect_header("33% covered")

    n.exec_lua(
      [[
      local report = ... .. "/coverage/lcov.info"
      vim.fn.writefile({ "SF:main.lua", "DA:2,1", "DA:3,1", "DA:4,1", "DA:5,0", "end_of_record" }, report .. ".new")
      assert(vim.uv.fs_rename(report .. ".new", report))
    ]],
      root
    )

    expect_header("66% covered")
  end)
end)
