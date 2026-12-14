local t = require("test.testutil")

local changes = require("pantry.packtools.adapters.changes")
local build = require("pantry.packtools.adapters.build")

local changed = function(kind)
  vim.api.nvim_exec_autocmds("PackChanged", {
    pattern = "/pack/nvim-mcp",
    data = { kind = kind, spec = { name = "nvim-mcp" }, path = "/pack/nvim-mcp", active = false },
  })
end

t.describe("packtools changes and build adapters", function()
  t.after_each(function()
    changes.stop()
  end)

  t.it("passes each PackChanged event on as a plugin's name, folder and kind", function()
    local seen = {}
    changes.listen(function(change)
      seen[#seen + 1] = change
    end)

    changed("update")

    t.eq({ { name = "nvim-mcp", path = "/pack/nvim-mcp", kind = "update" } }, seen)
  end)

  t.it("stops passing events on once stopped", function()
    local seen = {}
    changes.listen(function(change)
      seen[#seen + 1] = change
    end)

    changes.stop()
    changed("install")

    t.eq({}, seen)
  end)

  t.it("runs a Lua build with the plugin and gives its error as the output", function()
    local given, outcome
    build.run(function(plugin)
      given = plugin
      error("no parser", 0)
    end, { name = "nvim-treesitter", path = "/pack/nvim-treesitter" }, function(result)
      outcome = result
    end)

    t.eq(
      { { name = "nvim-treesitter", path = "/pack/nvim-treesitter" }, { code = 1, output = "no parser" } },
      { given, outcome }
    )
  end)
end)
