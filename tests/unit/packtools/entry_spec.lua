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

  t.it("keeps the version, when, setup and wake of a written entry", function()
    local entry = make_sut()
    local setup = function() end

    local checked = {
      entry.check({ src = "folke/flash.nvim", version = "v2.1.0", when = "startup", setup = setup, wake = false }, 1),
    }

    local normal =
      { name = "flash.nvim", src = flash, version = "v2.1.0", when = "startup", setup = setup, wake = false }
    t.eq({ normal, {} }, checked)
  end)

  t.it("names an entry by its written name", function()
    local entry = make_sut()

    local checked = entry.check({ src = "folke/flash.nvim", name = "flash" }, 1)

    t.eq("flash", checked.name)
  end)

  t.it("reads a local folder as an entry named after the folder", function()
    local entry = make_sut()

    local checked = entry.check({ dir = "~/code/pns/" }, 1)

    t.eq({ name = "pns", dir = "~/code/pns/", when = "late", wake = true }, checked)
  end)
end)
