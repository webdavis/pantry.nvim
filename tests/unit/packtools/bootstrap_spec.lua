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
    start = function(entry, path)
      settled[#settled + 1] = { entry.name, path }
      return { plugin = entry.name, state = "running", output = "" }
    end,
  }
  local actions = require("pantry.packtools.core.actions").new({
    session = {},
    locals = {
      read = function()
        return {}
      end,
    },
    pack = {
      get = function()
        return given.installed or {}
      end,
      update = function() end,
    },
    heads = function()
      return given.heads or {}
    end,
    succeeded = function()
      return given.succeeded or {}
    end,
    exists = function()
      return true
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

t.describe("packtools bootstrap of builds", function()
  t.it("runs each build not yet succeeded at the installed revision, then waits for it", function()
    local built = { name = "nvim-mcp", src = "file:///repos/nvim-mcp", build = "make" }
    local actions, settled, builds = make_sut({
      entries = { built },
      installed = { { spec = { name = "nvim-mcp" }, path = "/pack/nvim-mcp" } },
      heads = { ["/pack/nvim-mcp"] = "bbb" },
      succeeded = { ["nvim-mcp"] = "aaa" },
    })

    actions.bootstrap()

    t.eq({ { "nvim-mcp", "/pack/nvim-mcp" }, builds.busy }, { settled[2], settled[3] })
  end)

  t.it("runs the due builds when asked, waits for them and gives the rows of this run's builds", function()
    local actions = make_sut({
      entries = { { name = "nvim-mcp", src = "file:///repos/nvim-mcp", build = "make" } },
      installed = { { spec = { name = "nvim-mcp" }, path = "/pack/nvim-mcp" } },
      heads = { ["/pack/nvim-mcp"] = "bbb" },
      builds = { { plugin = "nvim-mcp", state = "done", output = "" } },
    })

    local rows, ok = actions.build_due()

    t.eq({ { { plugin = "nvim-mcp", build = "done" } }, true }, { rows, ok })
  end)

  t.it("waits for the builds already running before it starts the due ones", function()
    local actions, settled, builds = make_sut({
      entries = { { name = "nvim-mcp", src = "file:///repos/nvim-mcp", build = "make" } },
      installed = { { spec = { name = "nvim-mcp" }, path = "/pack/nvim-mcp" } },
      heads = { ["/pack/nvim-mcp"] = "bbb" },
    })

    actions.build_due()

    t.eq(builds.busy, settled[1])
  end)

  t.it("leaves a build that already ran during the install, so a failing one runs once and shows once", function()
    local actions, settled, builds = make_sut({
      entries = { { name = "nvim-mcp", src = "file:///repos/nvim-mcp", build = "make" } },
      installed = { { spec = { name = "nvim-mcp" }, path = "/pack/nvim-mcp" } },
      heads = { ["/pack/nvim-mcp"] = "bbb" },
      builds = { { plugin = "nvim-mcp", state = "failed", output = "make: not found" } },
    })

    local rows = actions.build_due()

    t.eq({ { builds.busy, builds.busy }, 1 }, { settled, #rows })
  end)
end)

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

  t.it("leaves a build that already ran while restoring, so a failing one runs once", function()
    local actions, settled, builds = make_sut({
      entries = { { name = "nvim-mcp", src = "file:///repos/nvim-mcp", build = "make" } },
      installed = { { spec = { name = "nvim-mcp" }, path = "/pack/nvim-mcp" } },
      heads = { ["/pack/nvim-mcp"] = "bbb" },
      builds = { { plugin = "nvim-mcp", state = "failed", output = "make: not found" } },
    })

    actions.bootstrap()

    t.eq({ builds.busy }, settled)
  end)
end)
