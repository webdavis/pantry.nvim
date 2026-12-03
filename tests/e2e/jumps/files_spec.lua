local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local Folder = require("tests.folder")
local f = Folder.browsing()
local eq = t.eq

t.describe("jumps files", function()
  Helpers.jumps_child()

  t.it("]f opens the next file", function()
    local dir = Folder.make({ "a10.txt", "a2.txt", "a1.txt" })
    f.open(dir, "a1.txt")

    local opened = f.press("]f")

    eq("a2.txt", opened)
  end)

  t.it("[f opens the previous file", function()
    local dir = Folder.make({ "a10.txt", "a2.txt", "a1.txt" })
    f.open(dir, "a10.txt")
    eq("a2.txt", f.press("[f"))
  end)

  t.it("an unnamed buffer in an empty folder says there are no files", function()
    local dir = Folder.make({})
    n.api.nvim_set_option_value("columns", 200, {})
    n.command("cd " .. vim.fn.fnameescape(dir))
    f.press("]f")
    eq("No files in " .. vim.fn.fnamemodify(dir, ":~"), f.message())
  end)
end)
