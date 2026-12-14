local t = require("test.testutil")
local plugin = require("tests.helpers.packtools_plugin")

local make_sut = function()
  return require("pantry.packtools")
end

t.describe("packtools jar actions", function()
  t.after_each(function()
    make_sut().disable()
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

  t.it("loads no build or restore code during setup when no entry has a build", function()
    local dir = plugin()
    local modules = { "pantry.packtools", "pantry.packtools.adapters.build", "pantry.packtools.adapters.changes" }
    local before = vim.tbl_map(function(name)
      return package.loaded[name] or false
    end, modules)
    for _, name in ipairs(modules) do
      package.loaded[name] = nil
    end
    local packtools = require("pantry.packtools")
    t.finally(function()
      packtools.disable()
      for at, name in ipairs(modules) do
        package.loaded[name] = before[at] or nil
      end
    end)

    packtools.setup({ plugins = { { dir = dir, when = "startup" } } })

    t.eq({ nil, nil }, { package.loaded[modules[2]], package.loaded[modules[3]] })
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
