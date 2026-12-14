local t = require("test.testutil")
local plugin = require("tests.helpers.packtools_plugin")

local make_sut = function()
  return require("pantry.packtools")
end

t.describe("packtools jar loading", function()
  t.after_each(function()
    make_sut().disable()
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
end)
