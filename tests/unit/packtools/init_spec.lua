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

    packtools.setup({})
    local after_setup = packtools.is_enabled()
    packtools.disable()

    t.eq({ true, false }, { after_setup, packtools.is_enabled() })
  end)

  t.it("changes nothing when an option is bad", function()
    local packtools = make_sut()

    local ok = pcall(packtools.setup, {}, { lazy = true })

    t.eq({ false, false }, { ok, packtools.is_enabled() })
  end)

  t.it("loads a startup plugin during setup", function()
    local packtools = make_sut()
    local dir, name = plugin()

    packtools.setup({ { dir = dir, when = "startup" } })

    t.eq(true, vim.g[name])
  end)

  t.it("loads a late plugin when the late batch's moment comes", function()
    local packtools = make_sut()
    local dir, name = plugin()

    packtools.setup({ { dir = dir } })

    t.eq(true, vim.g[name])
  end)

  t.it("loads an event plugin only when its event fires", function()
    local packtools = make_sut()
    local dir, name = plugin()

    packtools.setup({ { dir = dir, when = { event = "User", pattern = "PacktoolsJarEvent" } } })
    local before = vim.g[name]
    vim.api.nvim_exec_autocmds("User", { pattern = "PacktoolsJarEvent" })

    t.eq({ nil, true }, { before, vim.g[name] })
  end)

  t.it("wakes a plugin that has not loaded when its module is required", function()
    local packtools = make_sut()
    local dir, name = plugin()

    packtools.setup({ { dir = dir, when = { event = "User", pattern = "PacktoolsNeverFired" } } })

    t.eq({ "awake", true }, { require(name), vim.g[name] })
  end)
end)
