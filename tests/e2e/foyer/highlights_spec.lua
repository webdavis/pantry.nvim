local t = require("test.testutil")
local Highlights = require("pantry.foyer.highlights")
local eq = t.eq

t.describe("foyer highlights", function()
  local highlights
  t.before_each(function()
    highlights = Highlights.new()
  end)

  t.after_each(function()
    highlights.remove()
    vim.cmd("highlight clear")
  end)

  local link = function(name)
    return vim.api.nvim_get_hl(0, { name = name }).link
  end

  t.it("each foyer highlight links to a standard group, and a colorscheme can set its own", function()
    vim.api.nvim_set_hl(0, "PantryFoyerKey", { fg = "#ff0000" })
    highlights.install()
    eq({
      "Title",
      "PmenuSel",
      "CursorLine",
    }, { link("PantryFoyerTitle"), link("PantryFoyerKeyCurrent"), link("PantryFoyerCursorRow") })
    eq(0xff0000, vim.api.nvim_get_hl(0, { name = "PantryFoyerKey" }).fg)
    for name in pairs(vim.api.nvim_get_hl(0, {})) do
      if name:match("^PantryFoyer") and name ~= "PantryFoyerKey" then
        eq({ name, 1 }, { name, vim.fn.hlexists(link(name) or "") })
      end
    end
  end)

  t.it("the links come back after a colorscheme clears them", function()
    highlights.install()
    vim.cmd("highlight clear")
    vim.api.nvim_exec_autocmds("ColorScheme", {})
    eq("Title", link("PantryFoyerTitle"))
  end)

  t.it("removing foyer preserves an existing user link even when it matches the default", function()
    vim.api.nvim_set_hl(0, "PantryFoyerTitle", { link = "Title" })
    highlights.install()

    highlights.remove()

    eq("Title", link("PantryFoyerTitle"))
  end)
end)
