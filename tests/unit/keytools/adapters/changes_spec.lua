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

  t.it("calls the settled callback once after a burst of changes spread over many ticks", function()
    local changes = make_sut()
    local settled = 0
    changes.watch(function() end, function()
      settled = settled + 1
    end)

    for _ = 1, 41 do
      vim.api.nvim_exec_autocmds("User", { pattern = "LatePlugin" })
      local ticked = false
      vim.schedule(function()
        ticked = true
      end)
      vim.wait(1000, function()
        return ticked
      end)
    end
    vim.wait(1000, function()
      return settled > 0
    end)
    tick()

    t.eq(1, settled)
  end)
end)
