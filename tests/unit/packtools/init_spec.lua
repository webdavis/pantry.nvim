local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools")
end

local made = 0

local plugin = function()
  made = made + 1
  local name = "packtools_fake_" .. made
  t.finally(function()
    vim.g[name] = nil
  end)
  local dir = vim.fn.tempname() .. "/" .. name
  vim.fn.mkdir(dir .. "/plugin", "p")
  vim.fn.mkdir(dir .. "/lua", "p")
  vim.fn.writefile({ ("vim.g.%s = true"):format(name) }, dir .. "/plugin/" .. name .. ".lua")
  vim.fn.writefile({ "return 'awake'" }, dir .. "/lua/" .. name .. ".lua")
  return dir, name
end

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

  t.it("loads a startup plugin during setup", function()
    local packtools = make_sut()
    local dir, name = plugin()

    packtools.setup({ plugins = { { dir = dir, when = "startup" } } })

    t.eq(true, vim.g[name])
  end)

  t.it("loads a late plugin when the late batch's moment comes", function()
    local packtools = make_sut()
    local dir, name = plugin()

    packtools.setup({ plugins = { { dir = dir } } })

    t.eq(true, vim.g[name])
  end)

  t.it("loads an event plugin only when its event fires", function()
    local packtools = make_sut()
    local dir, name = plugin()

    packtools.setup({ plugins = { { dir = dir, when = { event = "User", pattern = "PacktoolsJarEvent" } } } })
    local before = vim.g[name]
    vim.api.nvim_exec_autocmds("User", { pattern = "PacktoolsJarEvent" })

    t.eq({ nil, true }, { before, vim.g[name] })
  end)

  t.it("wakes a plugin that has not loaded when its module is required", function()
    local packtools = make_sut()
    local dir, name = plugin()

    packtools.setup({ plugins = { { dir = dir, when = { event = "User", pattern = "PacktoolsNeverFired" } } } })

    t.eq({ "awake", true }, { require(name), vim.g[name] })
  end)

  t.it("shows the list's problems and still loads the good plugins", function()
    local packtools = make_sut()
    local dir, name = plugin()
    local real, seen = vim.notify, {}
    vim.notify = function(message)
      seen[#seen + 1] = message
    end

    local ok, wrong =
      pcall(packtools.setup, { plugins = { { dir = dir, when = "startup" }, { dir = dir .. "-other", wake = "no" } } })
    vim.notify = real

    assert(ok, wrong)
    t.eq({ { name .. "-other: wake must be true or false" }, true }, {
      vim.tbl_map(function(message)
        return message:gsub("^packtools: ", "")
      end, seen),
      vim.g[name],
    })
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

  t.it("loads no action, window or command-line code during setup", function()
    local packtools = make_sut()
    local dir = plugin()

    packtools.setup({ plugins = { { dir = dir, when = "startup" }, { dir = dir .. "-late" } } })

    local loaded = vim.tbl_filter(function(name)
      return name == "pantry.packtools.core.actions"
        or name == "pantry.packtools.adapters.cli"
        or name:find("^pantry%.packtools%.window") ~= nil
    end, vim.tbl_keys(package.loaded))
    t.eq({}, loaded)
  end)

  t.it("gives the actions over the plugins setup was given", function()
    local packtools = make_sut()
    local dir, name = plugin()

    packtools.setup({ plugins = { { dir = dir, when = "startup" } } })

    t.eq(
      { { name = name, state = "local", source = dir, when = "startup", loaded = true } },
      packtools.actions().list()
    )
  end)
end)
