local t = require("test.testutil")
local Jar = require("pantry.foyer.jar")
local Highlights = require("pantry.foyer.highlights")
local eq = t.eq

t.describe("foyer autoopen", function()
  local sut

  local make_sut = function()
    local screen = { shown = 0, close = function() end }
    screen.show = function(_, _, at_start)
      screen.shown = screen.shown + 1
      screen.at_start = at_start
    end
    sut = Jar.new(screen, {}, Highlights.new())
    return sut, screen
  end

  t.after_each(function()
    sut.disable()
    vim.cmd("silent! %argdelete")
  end)

  t.it("autoopen = false leaves the start alone", function()
    local foyer, screen = make_sut()
    foyer.setup({ autoopen = false })

    vim.api.nvim_exec_autocmds("VimEnter", { modeline = false })

    eq(0, screen.shown)
  end)

  t.it("a file added to the argument list after the start does not keep the screen away", function()
    local foyer, screen = make_sut()
    foyer.setup({})
    vim.cmd("argadd later.txt")
    vim.api.nvim_exec_autocmds("VimEnter", { modeline = false })
    eq(1, screen.shown)
  end)

  t.it(":Foyer shows the screen as asked for, so it says when there is nothing to show", function()
    local foyer, screen = make_sut()
    foyer.setup({ autoopen = false })
    vim.cmd("Foyer")
    eq({ 1, nil }, { screen.shown, screen.at_start })
  end)

  t.it("the start shows the screen as a start, so it stays away when there is nothing to show", function()
    local foyer, screen = make_sut()
    foyer.setup({})

    vim.api.nvim_exec_autocmds("VimEnter", { modeline = false })

    eq({ 1, true }, { screen.shown, screen.at_start })
  end)

  t.it("setup links the highlight groups of the screen", function()
    vim.cmd("highlight clear")
    make_sut().setup({ autoopen = false })
    eq("Comment", vim.api.nvim_get_hl(0, { name = "PantryFoyerContext" }).link)
  end)
end)
