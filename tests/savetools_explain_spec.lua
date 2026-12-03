local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local s = Helpers.saving("savetools")
local eq = t.eq

local explain = function()
  return n.exec_lua("return " .. [[require("pantry.savetools").explain()]])
end

t.describe("savetools explain", function()
  Helpers.new_child()

  t.it("explain() says a plain save does nothing extra", function()
    s.setup()
    s.changed_file()
    eq({ "Saving note.txt writes the file and does nothing else." }, explain())
  end)

  t.it("explain() lists what a save of a new script would do, without saving", function()
    s.setup()
    local root = s.folder()
    local path = root .. "/bin/deploy"
    s.open(path)
    s.change({ "#!/bin/sh" })
    eq({
      ("It would make the folder %s."):format(root .. "/bin"),
      "It would make deploy executable, because bin is in executable.always.",
    }, explain())
    eq(0, n.fn.isdirectory(root .. "/bin"))
  end)

  t.it("explain() says when a save would bring a deleted file back", function()
    s.setup()
    local path = s.changed_file()
    n.fn.delete(path)
    eq({ "note.txt is gone from disk, so a save would bring it back." }, explain())
  end)

  t.it("explain() says when the file changed on disk", function()
    s.setup()
    local path = s.changed_file()
    n.exec_lua("vim.wait(20)")
    n.fn.writefile({ "theirs" }, path)
    eq({ "note.txt changed on disk, so Neovim will ask before it overwrites that change." }, explain())
  end)

  t.it("explain() points to sudo() for a file you cannot write", function()
    s.setup()
    local path = s.file(s.folder(), "locked.txt")
    n.fn.setfperm(path, "r--r--r--")
    s.open(path)
    eq({ "You cannot write locked.txt. sudo() can save it." }, explain())
  end)

  t.it("checkhealth pantry lists savetools", function()
    s.setup()
    n.command("checkhealth pantry")
    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq(true, report:find("savetools is on", 1, true) ~= nil)
  end)
end)
