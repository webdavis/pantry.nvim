local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.entry")
end

local flash = "https://github.com/folke/flash.nvim"

t.describe("packtools entry", function()
  t.it("reads a source written alone as an entry that loads late and wakes on require", function()
    local entry = make_sut()

    local checked = { entry.check("folke/flash.nvim", 1) }

    t.eq({ { name = "flash.nvim", src = flash, when = "late", wake = true }, {} }, checked)
  end)
end)
