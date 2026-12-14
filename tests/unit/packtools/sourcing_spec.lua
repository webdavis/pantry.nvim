local t = require("test.testutil")

local sourcing = require("pantry.packtools.core.sourcing")

t.describe("packtools sourcing", function()
  t.it("leaves a late plugin's ftdetect to Neovim's startup when there is no screen", function()
    t.eq(false, sourcing.detects({ when = "late" }, true, false))
  end)

  t.it("reads the plugin files at once for a command or a load asked for during init", function()
    t.eq(
      { { "plugin", "after/plugin" }, { "plugin", "after/plugin" }, {} },
      { sourcing.folders({}, true, "command"), sourcing.folders({}, true, "asked"), sourcing.folders({}, true, "used") }
    )
  end)

  t.it("reads a loaded plugin's files again only during init, before Neovim reads them", function()
    t.eq(
      { { "plugin", "after/plugin" }, {} },
      { sourcing.folders({}, true, "files"), sourcing.folders({}, false, "files") }
    )
  end)
end)
