local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.config")
end

t.describe("packtools config", function()
  t.it("rejects options that are not a table, naming the option path", function()
    local config = make_sut()

    local ok, wrong = pcall(config.resolve, "fast")

    t.eq(false, ok)
    t.matches("pantry.packtools: expected table", wrong)
  end)

  t.it("rejects an option packtools does not know, naming its path", function()
    local config = make_sut()

    local ok, wrong = pcall(config.resolve, { lazy = true })

    t.eq(false, ok)
    t.matches("pantry.packtools.lazy: ", wrong)
  end)

  t.it("accepts the plugin list and the enabled flag pantry passes to every jar", function()
    local config = make_sut()
    local plugins = { { dir = "/code/mine" } }

    local resolved = config.resolve({ enabled = true, plugins = plugins })

    t.eq(plugins, resolved.plugins)
  end)

  t.it("accepts the number of days an update waits for new commits", function()
    t.eq(3, make_sut().resolve({ wait_days = 3 }).wait_days)
  end)

  t.it("accepts the folder of the config's setup files", function()
    t.eq("/c/lua/setup", make_sut().resolve({ setup_dir = "/c/lua/setup" }).setup_dir)
  end)

  t.it("accepts the setup file names a config check never reports", function()
    t.eq({ "early" }, make_sut().resolve({ setup_ignore = { "early" } }).setup_ignore)
  end)

  t.it("accepts a daily update check or none, and rejects any other value", function()
    local config = make_sut()

    local ok, wrong = pcall(config.resolve, { check_updates = "weekly" })

    t.eq({ "daily", false, false }, {
      config.resolve({ check_updates = "daily" }).check_updates,
      config.resolve({ check_updates = false }).check_updates,
      ok,
    })
    t.matches('pantry.packtools.check_updates: expected "daily" or false', wrong)
  end)

  t.it("rejects a plugin list that is not a table, naming its path", function()
    local config = make_sut()

    local ok, wrong = pcall(config.resolve, { plugins = "oil" })

    t.eq(false, ok)
    t.matches("pantry.packtools.plugins: expected table", wrong)
  end)
end)
