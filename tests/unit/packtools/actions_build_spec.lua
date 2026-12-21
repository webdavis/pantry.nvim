local t = require("test.testutil")

local mcp = { name = "nvim-mcp", src = "https://github.com/linw1995/nvim-mcp", build = "cargo install --path ." }

local make_sut = function(entries, installed)
  local started = {}
  local actions = require("pantry.packtools.core.actions").new({
    session = {},
    locals = {
      read = function()
        return {}
      end,
    },
    pack = {
      get = function()
        return installed or {}
      end,
    },
    heads = function()
      return {}
    end,
    entries = function()
      return entries
    end,
    builds = {
      rows = function()
        return { { plugin = "nvim-mcp", state = "done", output = "built" } }
      end,
      start = function(entry, path)
        started[#started + 1] = { entry.name, path }
        return { plugin = entry.name, state = "running", output = "" }
      end,
    },
  })
  return actions, started
end

t.describe("packtools build actions", function()
  t.it("gives every build's row", function()
    local actions = make_sut({ mcp })

    t.eq({ { plugin = "nvim-mcp", state = "done", output = "built" } }, actions.builds())
  end)

  t.it("reruns one plugin's build in its folder by name", function()
    local actions, started = make_sut({ mcp }, { { spec = { name = "nvim-mcp" }, path = "/pack/nvim-mcp" } })

    local rows = actions.build("nvim-mcp")

    t.eq({ { { plugin = "nvim-mcp", state = "running", output = "" } }, { { "nvim-mcp", "/pack/nvim-mcp" } } }, {
      rows,
      started,
    })
  end)

  t.it("reruns a local folder's build in that folder", function()
    local actions, started = make_sut({ { name = "mine", dir = "/code/mine", build = "make" } })

    actions.build("mine")

    t.eq({ { "mine", "/code/mine" } }, started)
  end)

  t.it("refuses to rebuild a plugin that has no build step", function()
    local actions = make_sut({ { name = "oil", src = "https://github.com/stevearc/oil.nvim" } })

    t.eq({ { plugin = "oil", state = "failed", output = "has no build step in the list" } }, actions.build("oil"))
  end)

  t.it("refuses to rebuild a plugin that is not installed", function()
    local actions = make_sut({ mcp })

    t.eq({ { plugin = "nvim-mcp", state = "failed", output = "is not installed" } }, actions.build("nvim-mcp"))
  end)
end)
