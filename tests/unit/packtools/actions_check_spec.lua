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
end)
