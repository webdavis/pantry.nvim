local t = require("test.testutil")
local Helpers = require("tests.helpers")
local ansible = require("tests.helpers.ansible")
local n = Helpers.n
local eq = t.eq

local LINKS = {
  PantryAnsibleOk = "DiagnosticOk",
  PantryAnsibleChanged = "DiagnosticWarn",
  PantryAnsibleFailed = "DiagnosticError",
  PantryAnsibleSkipped = "Comment",
  PantryAnsibleRunning = "DiagnosticInfo",
  PantryAnsibleHeading = "Title",
  PantryAnsibleKey = "Special",
  PantryAnsibleSelected = "CursorLine",
  PantryAnsibleDim = "Comment",
}

local links = function()
  return n.exec_lua(
    [[
    local found = {}
    for name in pairs(...) do
      found[name] = vim.api.nvim_get_hl(0, { name = name }).link or "none"
    end
    return found
  ]],
    LINKS
  )
end

local load = function()
  n.command("Ansible view")
end

t.describe("ansible highlight groups", function()
  Helpers.new_child()

  t.it("the jar links its groups to standard groups once its parts load", function()
    ansible.setup()

    load()

    eq(LINKS, links())
  end)

  t.it("a group you set yourself stays yours, and disable leaves it", function()
    n.command("highlight PantryAnsibleFailed guifg=#ff0000")
    ansible.setup()
    load()

    n.exec_lua("require('pantry.ansible').disable()")

    eq(0xff0000, n.exec_lua("return vim.api.nvim_get_hl(0, { name = 'PantryAnsibleFailed' }).fg"))
    eq("none", links().PantryAnsibleOk)
  end)

  t.it("a new colorscheme gets the links again", function()
    ansible.setup()
    load()

    n.command("colorscheme default")

    eq(LINKS, links())
  end)
end)
