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
