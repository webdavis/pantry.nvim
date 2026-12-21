local t = require("test.testutil")
local try = require("pantry.packtools.core.try")

t.describe("packtools try", function()
  t.it("gives a problem row for an address it cannot read", function()
    t.eq(
      { problem = { plugin = "not an address", field = "src", message = "is neither owner/repo nor an address" } },
      try.plan("not an address")
    )
  end)

  t.it("writes a tried plugin as a list entry to paste, naming it only when the address does not", function()
    t.eq({ '{ src = "https://github.com/stevearc/oil.nvim" }', '{ src = "https://x.org/oil", name = "oil.nvim" }' }, {
      try.entry("oil.nvim", "https://github.com/stevearc/oil.nvim"),
      try.entry("oil.nvim", "https://x.org/oil"),
    })
  end)

  t.it("forgets at the next start every tried plugin that was not kept", function()
    t.eq({ "flash" }, try.stale({ oil = { src = "a", kept = true }, flash = { src = "b" } }, {}))
  end)

  t.it("forgets a kept plugin once the plugin list has an entry for it", function()
    local plugins = { { src = "https://github.com/stevearc/oil.nvim" } }

    t.eq({ "oil.nvim" }, try.stale({ ["oil.nvim"] = { src = "a", kept = true } }, plugins))
  end)

  t.it("loads a kept plugin at each start until the plugin list has an entry for it", function()
    local tried =
      { ["oil.nvim"] = { src = "a", kept = true }, mini = { src = "b", kept = true }, flash = { src = "c" } }

    t.eq({ "oil.nvim" }, try.kept(tried, { { src = "echasnovski/mini.nvim", name = "mini" } }))
  end)

  t.it("runs a clean Neovim whose every XDG folder lies under the temp folder", function()
    local run = try.clean_run("nvim", "lua install()", "/tmp/t")

    t.eq({
      { "nvim", "--clean", "-c", "lua install()" },
      {
        XDG_CACHE_HOME = "/tmp/t/cache",
        XDG_CONFIG_HOME = "/tmp/t/config",
        XDG_DATA_HOME = "/tmp/t/data",
        XDG_STATE_HOME = "/tmp/t/state",
      },
    }, { run.argv, run.env })
  end)

  t.it("writes the clean run as one shell command, quoting each part", function()
    local run = { argv = { "nvim", "-c", "it's" }, env = { XDG_DATA_HOME = "/t/data", XDG_CACHE_HOME = "/t/cache" } }

    t.eq([[env 'XDG_CACHE_HOME=/t/cache' 'XDG_DATA_HOME=/t/data' 'nvim' '-c' 'it'\''s']], try.shell(run))
  end)
end)
