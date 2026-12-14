local t = require("test.testutil")

local events = require("pantry.packtools.adapters.events")

t.describe("packtools events", function()
  t.it("runs once, the first time any of its events fires", function()
    local runs = 0
    events.once({ event = { "User" }, pattern = "PacktoolsFirst" }, function()
      runs = runs + 1
    end)

    vim.api.nvim_exec_autocmds("User", { pattern = "PacktoolsOther" })
    vim.api.nvim_exec_autocmds("User", { pattern = "PacktoolsFirst" })
    vim.api.nvim_exec_autocmds("User", { pattern = "PacktoolsFirst" })

    t.eq(1, runs)
  end)
end)
