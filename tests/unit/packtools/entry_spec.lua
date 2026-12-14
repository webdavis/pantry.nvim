local t = require("test.testutil")

local make_sut = function()
  return require("pantry.packtools.core.entry")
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

  t.it("reports a name that is not text and names the entry after its source", function()
    local entry = make_sut()

    local checked = { entry.check({ src = "folke/flash.nvim", name = 42 }, 3) }

    local problem = { plugin = "flash.nvim", field = "name", message = "must be text" }
    t.eq({ "flash.nvim", { problem } }, { checked[1].name, checked[2] })
  end)

  t.it("keeps a version range for vim.pack to resolve", function()
    local entry = make_sut()
    local range = vim.version.range("1.*")

    local checked = { entry.check({ src = "folke/flash.nvim", version = range }, 3) }

    t.eq({ true, {} }, { checked[1].version == range, checked[2] })
  end)

  t.it("reports a version that is not text and leaves the version out", function()
    local entry = make_sut()

    local checked = { entry.check({ src = "folke/flash.nvim", version = 42 }, 3) }

    local problem = { plugin = "flash.nvim", field = "version", message = "must be text or a version range" }
    t.eq({ vim.NIL, { problem } }, { checked[1].version or vim.NIL, checked[2] })
  end)

  t.it("reports a setup that is not a function and leaves it out", function()
    local entry = make_sut()

    local checked = { entry.check({ src = "folke/flash.nvim", setup = { jump = true } }, 3) }

    local problem = { plugin = "flash.nvim", field = "setup", message = "must be a function" }
    t.eq({ vim.NIL, { problem } }, { checked[1].setup or vim.NIL, checked[2] })
  end)

  t.it("reports a wake that is not true or false and wakes the plugin on require", function()
    local entry = make_sut()

    local checked = { entry.check({ src = "folke/flash.nvim", wake = "no" }, 3) }

    local problem = { plugin = "flash.nvim", field = "wake", message = "must be true or false" }
    t.eq({ true, { problem } }, { checked[1].wake, checked[2] })
  end)

  t.it("reports a when it cannot read and loads the plugin late", function()
    local entry = make_sut()

    local checked = { entry.check({ src = "folke/flash.nvim", when = "VeryLazy" }, 3) }

    local problem = { plugin = "flash.nvim", field = "when", message = "must be startup, late or an event description" }
    t.eq({ "late", { problem } }, { checked[1].when, checked[2] })
  end)

  t.it("reports each unknown field", function()
    local entry = make_sut()

    local _, problems = entry.check({ src = "folke/flash.nvim", event = "VeryLazy" }, 3)

    t.eq({ { plugin = "flash.nvim", field = "event", message = "is not a field packtools knows" } }, problems)
  end)

  t.it("gives no entry for a source it cannot read and names the problem by the entry's place", function()
    local entry = make_sut()

    local checked = { entry.check({ src = "flash.nvim" }, 3) }

    local problem = { plugin = 3, field = "src", message = "is neither owner/repo nor an address" }
    t.eq({ nil, { problem } }, checked)
  end)

  t.it("gives no entry for an entry with neither a src nor a dir", function()
    local entry = make_sut()

    local checked = { entry.check({ name = "flash" }, 3) }

    t.eq({ nil, { { plugin = "flash", field = "src", message = "is missing, and so is dir" } } }, checked)
  end)

  t.it("gives no entry for a src or dir that is not text", function()
    local entry = make_sut()

    local checked = { { entry.check({ src = 42 }, 3) }, { entry.check({ dir = true }, 4) } }

    t.eq({
      { nil, { { plugin = 3, field = "src", message = "must be text" } } },
      { nil, { { plugin = 4, field = "dir", message = "must be text" } } },
    }, checked)
  end)

  t.it("gives no entry for an entry with both a src and a dir", function()
    local entry = make_sut()

    local checked = { entry.check({ src = "folke/flash.nvim", dir = "~/code/flash.nvim" }, 3) }

    t.eq({ nil, { { plugin = 3, field = "dir", message = "cannot be set beside src" } } }, checked)
  end)

  t.it("gives no entry for an entry that is neither text nor a table", function()
    local entry = make_sut()

    local checked = { entry.check(true, 3) }

    t.eq({ nil, { { plugin = 3, message = "must be owner/repo, an address or a table" } } }, checked)
  end)
end)
