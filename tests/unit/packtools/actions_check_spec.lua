local t = require("test.testutil")
local make_sut = require("tests.helpers.packtools_actions").make_sut

t.describe("packtools check action", function()
  t.it("gives a plugin that loads alone a plain row and one that throws its first error line", function()
    local actions = make_sut({
      loads = {
        oil = { code = 0, stderr = "" },
        flash = { code = 1, stderr = "\nE5113: lua/flash.lua:3: boom\nstack traceback:\n\t..." },
      },
    })

    t.eq({
      { plugin = "oil" },
      { plugin = "flash", message = "E5113: lua/flash.lua:3: boom", undo = true },
    }, actions.check({ "oil", "flash" }))
  end)

  t.it("checks only the plugins an update moved and adds their rows", function()
    local actions, pack = make_sut({
      installed = { oil = { rev = "aaa" }, flash = { rev = "bbb" } },
      loads = { oil = { code = 1, stderr = "boom" } },
    })
    pack.after = { oil = "ccc" }

    t.eq({
      { plugin = "oil", from = "aaa", to = "ccc" },
      { plugin = "oil", message = "boom", undo = true },
    }, actions.update({ "oil", "flash" }))
    t.eq({ "oil" }, pack.loaded)
  end)

  t.it("loads a plugin again with each listed plugin that provides a missing module", function()
    local actions = make_sut({
      modules = { oil = { "oil" }, plenary = { "plenary" }, nui = { "nui" } },
      loads = {
        oil = function(extras)
          for _, wanted in ipairs({ "plenary", "nui" }) do
            if not vim.tbl_contains(extras, wanted) then
              return { code = 1, stderr = ("module '%s.x' not found:"):format(wanted) }
            end
          end
          return { code = 0, stderr = "" }
        end,
      },
    })

    t.eq({ { plugin = "oil" } }, actions.check({ "oil" }))
  end)
end)
