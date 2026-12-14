local t = require("test.testutil")

local events = require("pantry.packtools.adapters.events")

t.describe("packtools events", function()
  t.after_each(function()
    events.clear()
  end)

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

  t.it("removes every trigger it armed", function()
    local runs = 0
    events.once({ event = "User", pattern = "PacktoolsCleared" }, function()
      runs = runs + 1
    end)

    events.clear()
    vim.api.nvim_exec_autocmds("User", { pattern = "PacktoolsCleared" })

    t.eq(0, runs)
  end)
end)
