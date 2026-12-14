local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.adapters.changes")
end

local tick = function()
  vim.wait(20, function()
    return false
  end)
end

t.describe("keytools changes adapter", function()
  t.after_each(function()
    make_sut().stop()
  end)

  t.it("calls back once for many events in one tick that may change mappings", function()
    local changes = make_sut()
    local calls = 0
    changes.watch(function()
      calls = calls + 1
    end)

    for _ = 1, 5 do
      vim.api.nvim_exec_autocmds("User", { pattern = "SomePlugin" })
      vim.api.nvim_exec_autocmds("SourcePost", {})
    end
    tick()

    t.eq(1, calls)
  end)
end)
