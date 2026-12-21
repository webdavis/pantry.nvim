local t = require("test.testutil")
local eq = t.eq

local folders = function(...)
  local base = vim.fn.resolve(vim.fn.tempname())
  for _, name in ipairs({ ... }) do
    vim.fn.mkdir(base .. "/" .. name, "p")
  end
  return base
end

local make_sut = function(trusted, answers)
  local asked = {}
  local part = require("pantry.ansible.trust.part").new({
    fs = vim.fs,
    uv = vim.uv,
    confirm = function(question)
      asked[#asked + 1] = question
      return table.remove(answers or {}, 1) == true
    end,
    display = function(path)
      return path
    end,
  })
  part.setup({ trusted_folders = trusted or {} })
  return part, asked
end

t.describe("ansible trust", function()
  t.it(
    "a project in a trusted folder or deeper runs with no question, and a folder that shares its prefix asks",
    function()
      local base = folders("work/a/b", "work-evil")
      local trust, asked = make_sut({ base .. "/work" })

      local allowed =
        { trust.allow(base .. "/work"), trust.allow(base .. "/work/a/b"), (trust.allow(base .. "/work-evil")) }

      eq({ true, true, false }, allowed)
      eq({
        ("ansible: %s/work-evil is not a trusted folder. Let the jar run its programs, inventory, plugins and vault password script?"):format(
          base
        ),
      }, asked)
    end
  )

  t.it("a project reached through a symbolic link, or a trusted folder given as one, compares by real path", function()
    local base = folders("work/project", "elsewhere")
    vim.uv.fs_symlink(base .. "/work/project", base .. "/elsewhere/link")
    vim.uv.fs_symlink(base .. "/work", base .. "/alias")
    local by_link = make_sut({ base .. "/work" })
    local by_alias = make_sut({ base .. "/alias" })

    eq({ true, true }, { by_link.approved(base .. "/elsewhere/link"), by_alias.approved(base .. "/work/project") })
  end)

  t.it("a project folder that does not exist is never trusted and asks nothing", function()
    local base = folders("work")
    local trust, asked = make_sut({ base .. "/work" }, { true })

    eq({ false, false, {} }, { trust.allow(base .. "/work/gone"), trust.approved(base .. "/work/gone"), asked })
  end)

  t.it("a yes lasts until Neovim quits, through setup and disable", function()
    local base = folders("project")
    local trust = make_sut({}, { true })

    local first = trust.allow(base .. "/project")
    trust.setup({ trusted_folders = {} })
    local after_setup = trust.approved(base .. "/project")
    trust.disable()

    eq({ true, true, true }, { first, after_setup, trust.approved(base .. "/project") })
    eq(false, make_sut().approved(base .. "/project"))
  end)

  t.it(
    "a trusted folder the jar used stays approved when it leaves trusted_folders, and an unused one does not",
    function()
      local base = folders("work/used", "work/unused")
      local trust = make_sut({ base .. "/work" })

      trust.allow(base .. "/work/used")
      trust.setup({ trusted_folders = {} })

      eq({ true, false }, { trust.approved(base .. "/work/used"), trust.approved(base .. "/work/unused") })
    end
  )

  t.it("a no to opening a vault holds for later vaults, and an explicit request asks again", function()
    local base = folders("project")
    local trust, asked = make_sut({}, { false, true })

    local opened = { trust.allow(base .. "/project", true), trust.allow(base .. "/project", true), #asked }
    local requested = trust.allow(base .. "/project")

    eq({ { false, false, 1 }, true, 2 }, { opened, requested, #asked })
  end)
end)
