local t = require("test.testutil")

local make_sut = function(entries, outcome)
  local seen = { runs = {}, loads = {}, notices = {}, progress = {}, succeeded = {} }
  local builds = require("pantry.packtools.core.builds").new({
    later = function(run)
      seen.later = run
    end,
    load = function(entry)
      seen.loads[#seen.loads + 1] = entry.name
    end,
    run = function(build, plugin, done)
      seen.runs[#seen.runs + 1] = { build, plugin }
      done(outcome or { code = 0, output = "built" })
    end,
    succeeded = function(name)
      seen.succeeded[#seen.succeeded + 1] = name
    end,
    notice = function(problem)
      seen.notices[#seen.notices + 1] = problem
    end,
    progress = function(step)
      seen.progress[#seen.progress + 1] = step
    end,
  })
  builds.watch(entries)
  return builds, seen
end

local mcp = { name = "nvim-mcp", build = "cargo install --locked --path ." }

t.describe("packtools builds", function()
  t.it("runs a plugin's build in its folder once vim.pack has installed it", function()
    local builds, seen = make_sut({ mcp })

    builds.changed({ name = "nvim-mcp", path = "/pack/nvim-mcp", kind = "install" })
    seen.later()

    t.eq({ { mcp.build, { name = "nvim-mcp", path = "/pack/nvim-mcp" } } }, seen.runs)
  end)

  t.it("keeps a running build as a row until it ends", function()
    local builds = make_sut({ mcp })

    builds.changed({ name = "nvim-mcp", path = "/pack/nvim-mcp", kind = "update" })

    t.eq({ true, { { plugin = "nvim-mcp", state = "running", output = "" } } }, { builds.busy(), builds.rows() })
  end)

  t.it("keeps a finished build's output as its row", function()
    local builds, seen = make_sut({ mcp })
    builds.changed({ name = "nvim-mcp", path = "/pack/nvim-mcp", kind = "update" })

    seen.later()

    t.eq({ false, { { plugin = "nvim-mcp", state = "done", output = "built" } } }, { builds.busy(), builds.rows() })
  end)

  t.it("leaves a deleted plugin and a plugin with no build alone", function()
    local builds = make_sut({ mcp, { name = "oil" } })

    builds.changed({ name = "nvim-mcp", path = "/pack/nvim-mcp", kind = "delete" })
    builds.changed({ name = "oil", path = "/pack/oil", kind = "install" })

    t.eq({}, builds.rows())
  end)

  t.it("names the plugin whose build failed in a notice", function()
    local builds, seen = make_sut({ mcp }, { code = 1, output = "cargo: not found" })
    builds.changed({ name = "nvim-mcp", path = "/pack/nvim-mcp", kind = "install" })

    seen.later()

    t.eq({ { plugin = "nvim-mcp", field = "build", message = "failed: cargo: not found" } }, seen.notices)
  end)

  t.it("fails a build stopped by a signal, says so and records nothing", function()
    local builds, seen = make_sut({ mcp }, { code = 0, signal = 15, output = "" })
    builds.changed({ name = "nvim-mcp", path = "/pack/nvim-mcp", kind = "install" })

    seen.later()

    t.eq(
      { { { plugin = "nvim-mcp", state = "failed", output = "stopped by signal 15" } }, {} },
      { builds.rows(), seen.succeeded }
    )
  end)

  t.it("names the plugin when its build starts and when it ends", function()
    local builds, seen = make_sut({ mcp })
    builds.changed({ name = "nvim-mcp", path = "/pack/nvim-mcp", kind = "install" })

    seen.later()

    t.eq({
      { plugin = "nvim-mcp", field = "build", message = "started" },
      { plugin = "nvim-mcp", field = "build", message = "done" },
    }, seen.progress)
  end)

  t.it("loads a plugin before its Lua build runs", function()
    local update = { name = "nvim-treesitter", build = function() end }
    local builds, seen = make_sut({ update })
    builds.changed({ name = "nvim-treesitter", path = "/pack/nvim-treesitter", kind = "install" })

    seen.later()

    t.eq({ "nvim-treesitter" }, seen.loads)
  end)

  t.it("says whether any entry has a build to watch for", function()
    local builds = make_sut({})

    t.eq({ false, true }, { builds.watch({ { name = "oil" } }), builds.watch({ mcp }) })
  end)
end)
