local t = require("test.testutil")
local eq = t.eq

local real_screen = require("pantry.foyer.screen")

t.describe("foyer auto", function()
  t.after_each(function()
    pcall(require("pantry.foyer").disable)
    package.loaded["pantry.foyer.screen"] = real_screen
    package.loaded["pantry.foyer"] = nil
    vim.cmd("silent! %argdelete")
  end)

  t.it("auto = false leaves the start alone", function()
    require("pantry.foyer").setup({ auto = false })
    eq({}, vim.api.nvim_get_autocmds({ group = "pantry.foyer" }))
  end)

  t.it("a file added to the argument list after the start does not keep the screen away", function()
    local shown = 0
    package.loaded["pantry.foyer.screen"] = {
      show = function()
        shown = shown + 1
      end,
    }
    package.loaded["pantry.foyer"] = nil
    require("pantry.foyer").setup({})
    vim.cmd("argadd later.txt")
    vim.api.nvim_exec_autocmds("VimEnter", { group = "pantry.foyer" })
    eq(1, shown)
  end)

  t.it(":Foyer shows the screen", function()
    local shown = 0
    package.loaded["pantry.foyer.screen"] = {
      show = function()
        shown = shown + 1
      end,
    }
    package.loaded["pantry.foyer"] = nil
    require("pantry.foyer").setup({ auto = false })
    vim.cmd("Foyer")
    eq(1, shown)
  end)

  t.it("setup links the highlight groups of the screen", function()
    vim.cmd("highlight clear")
    require("pantry.foyer").setup({ auto = false })
    eq("Pmenu", vim.api.nvim_get_hl(0, { name = "PantryFoyerKey" }).link)
  end)
end)
