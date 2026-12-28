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

  t.it("a message too long for the message line loses its middle, so it never asks for Enter", function()
    local long = "b_file_with_a_name_that_is_longer_than_a_narrow_screen.txt"
    local dir = Folder.make({ "a.txt", long })
    n.api.nvim_set_option_value("columns", 40, {})
    f.open(dir, "a.txt")

    eq(long, f.press("]f"))

    eq(false, n.api.nvim_get_mode().blocking)
    t.matches("^2/2 b_file_[%w_]*…[%w_]*_screen%.txt$", f.message())
  end)

  t.it("an unnamed buffer in an empty folder says there are no files", function()
    local dir = Folder.make({})
    n.api.nvim_set_option_value("columns", 200, {})
    n.command("cd " .. vim.fn.fnameescape(dir))
    f.press("]f")
    eq("No files in " .. vim.fn.fnamemodify(dir, ":~"), f.message())
  end)
end)
