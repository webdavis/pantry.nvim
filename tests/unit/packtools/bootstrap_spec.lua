local t = require("test.testutil")

local make_sut = function(given)
  local settled = {}
  local builds = {
    busy = function()
      return false
    end,
    rows = function()
      return given.builds or {}
    end,
  }
  local actions = require("pantry.packtools.core.actions").new({
    pack = {
      get = function()
        return given.installed or {}
      end,
      update = function() end,
    },
    heads = function()
      return {}
    end,
    entries = function()
      return given.entries or {}
    end,
    records = require("pantry.packtools.core.records").new(),
    builds = builds,
    settle = function(busy)
      settled[#settled + 1] = busy
    end,
  })
  return actions, settled, builds
end

local mcp = { name = "nvim-mcp", src = "file:///repos/nvim-mcp", when = "late" }

t.describe("packtools bootstrap", function()
  t.it("waits for the build steps, then gives each one's row and says it worked", function()
    local actions, settled, builds = make_sut({ builds = { { plugin = "nvim-mcp", state = "done", output = "" } } })

    local rows, ok = actions.bootstrap()

    t.eq({ { { plugin = "nvim-mcp", build = "done" } }, true, { builds.busy } }, { rows, ok, settled })
  end)

  t.it("fails with a row for a failed build step and one for a plugin not installed", function()
    local actions = make_sut({
      entries = { mcp },
      builds = { { plugin = "blink.nvim", state = "failed", output = "cargo: not found" } },
    })

    local rows, ok = actions.bootstrap()

    t.eq({
      {
        { plugin = "nvim-mcp", message = "is not installed" },
        { plugin = "blink.nvim", build = "cargo: not found", message = "its build step failed" },
      },
      false,
    }, { rows, ok })
  end)
end)
