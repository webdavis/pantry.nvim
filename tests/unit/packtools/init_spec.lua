local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools")
end

local plugin = require("tests.helpers.packtools_plugin")

t.describe("packtools jar", function()
  t.after_each(function()
    make_sut().disable()
  end)

  t.it("is on after setup and off after disable", function()
    local packtools = make_sut()

    packtools.setup({ plugins = {} })
    local after_setup = packtools.is_enabled()
    packtools.disable()

    t.eq({ true, false }, { after_setup, packtools.is_enabled() })
  end)

  t.it("changes nothing when an option is bad", function()
    local packtools = make_sut()

    local ok = pcall(packtools.setup, { lazy = true })

    t.eq({ false, false }, { ok, packtools.is_enabled() })
  end)

  t.it("takes its plugin list from the options pantry gives it", function()
    local dir, name = plugin()

    require("pantry").setup({ packtools = { plugins = { { dir = dir, when = "startup" } } } })

    t.eq(true, vim.g[name])
  end)

  t.it("leaves one wake-up step and one trigger when setup runs twice", function()
    local packtools = make_sut()
    local dir = plugin()
    local listed = { { dir = dir, when = { event = "User", pattern = "PacktoolsTwice" } } }
    packtools.setup({ plugins = {} })
    local loaders = #package.loaders

    packtools.setup({ plugins = listed })
    packtools.setup({ plugins = listed })

    t.eq(
      { loaders, 1 },
      { #package.loaders, #vim.api.nvim_get_autocmds({ event = "User", pattern = "PacktoolsTwice" }) }
    )
  end)

  t.it("removes the wake-up step and the triggers on disable", function()
    local packtools = make_sut()
    local dir, name = plugin()
    packtools.setup({ plugins = {} })
    local loaders = #package.loaders
    packtools.setup({ plugins = { { dir = dir, when = { event = "User", pattern = "PacktoolsDisabled" } } } })

    packtools.disable()
    vim.api.nvim_exec_autocmds("User", { pattern = "PacktoolsDisabled" })

    t.eq({ loaders - 1, nil }, { #package.loaders, vim.g[name] })
  end)

  t.it("leaves no autocommand group behind on disable", function()
    local packtools = make_sut()
    local dir = plugin()
    packtools.setup({ plugins = { { dir = dir, when = { event = "User", pattern = "PacktoolsGone" } } } })

    packtools.disable()

    t.eq({ 0, 0 }, { vim.fn.exists("#packtools_triggers"), vim.fn.exists("#packtools_moment") })
  end)
end)
