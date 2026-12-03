local t = require("test.testutil")
local Helpers = require("tests.helpers")
local Screen = require("test.functional.ui.screen")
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

t.describe("sticky-context coverage in the header", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("refreshes the function after a report is replaced without moving the cursor", function()
    local screen = Screen.new(80, 24, { rgb = true }, n.get_session())
    local root = n.exec_lua(ROOT_SETUP)
    screen:expect({ any = "33%% covered" })

    n.exec_lua(
      [[
      local report = ... .. "/coverage/lcov.info"
      vim.fn.writefile({ "SF:main.lua", "DA:2,1", "DA:3,1", "DA:4,1", "DA:5,0", "end_of_record" }, report .. ".new")
      assert(vim.uv.fs_rename(report .. ".new", report))
    ]],
      root
    )

    screen:expect({ any = "66%% covered" })
  end)

  t.it("rejects an out-of-range coverage limit without disabling the active setup", function()
    local sticky = 'require("pantry.sticky-context")'
    local setup = sticky .. ".setup({ enabled = false, limits = { coverage = 101 } })"

    local message = t.pcall_err(n.exec_lua, setup)

    t.matches("pantry%.sticky%-context%.limits%.coverage", message)
    t.eq(true, n.exec_lua("return " .. sticky .. ".is_enabled()"))
  end)
end)
