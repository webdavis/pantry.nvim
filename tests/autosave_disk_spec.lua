local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local s = Helpers.saving()
local eq = t.eq

local rewritten_by_someone_else = function(path)
  n.exec_lua([[
    vim.api.nvim_create_autocmd("FileChangedShell", {
      callback = function()
        vim.v.fcs_choice = ""
      end,
    })
    vim.wait(20)
  ]])
  n.fn.writefile({ "theirs" }, path)
end

local mentions = function(notice, text)
  return notice ~= nil and notice:find(text, 1, true) ~= nil
end

t.describe("autosave disk", function()
  Helpers.new_child()

  t.it("a file that changed on disk is not overwritten, and autosave says so once", function()
    s.setup()
    local path = s.changed_file()
    rewritten_by_someone_else(path)
    s.leave()
    n.command("buffer #")
    s.leave()
    eq({ "theirs" }, s.on_disk(path))
    eq(1, #s.notices())
    eq(true, mentions(s.notices()[1], "changed on disk"))
  end)

  t.it("reloading the changed file lets autosave save it again", function()
    s.setup()
    local path = s.changed_file()
    rewritten_by_someone_else(path)
    s.leave()
    n.command("buffer #")
    n.command("edit!")
    s.change({ "mine again" })
    s.leave()
    eq({ "mine again" }, s.on_disk(path))
  end)

  t.it("a file that was deleted underneath is not recreated", function()
    s.setup()
    local path = s.changed_file()
    n.fn.delete(path)
    s.leave()
    eq(0, n.fn.filereadable(path))
    eq(true, mentions(s.notices()[1], "gone from disk"))
  end)

  t.it("a file you cannot write is skipped, and autosave says so once", function()
    s.setup()
    local path = s.file(s.folder(), "locked.txt")
    n.fn.setfperm(path, "r--r--r--")
    s.open(path)
    s.change()
    s.leave()
    n.command("buffer #")
    s.leave()
    eq({ "on disk" }, s.on_disk(path))
    eq(1, #s.notices())
    eq(true, mentions(s.notices()[1], "cannot write"))
  end)

  t.it("saving by hand after a disk change clears the notice for the next one", function()
    s.setup()
    local path = s.changed_file()
    rewritten_by_someone_else(path)
    s.leave()
    n.command("buffer #")
    n.command("silent write!")
    s.change({ "mine again" })
    rewritten_by_someone_else(path)
    s.leave()
    eq(2, #s.notices())
  end)
end)
