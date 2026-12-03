local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local r = require("tests.helpers.autoreload")()
local eq = t.eq

local open_watches = function()
  return n.exec_lua("return _G.loop.open_watches()")
end

local followed_file = function()
  r.fake_loop()
  local path = r.file(r.folder(), "note.txt")
  r.open(path)
  r.follow()
  return path
end

t.describe("autoreload follows", function()
  Helpers.new_child()

  t.it("watching a buffer twice keeps one watch", function()
    followed_file()
    r.follow()
    eq(1, open_watches())
  end)

  t.it("an unwatched buffer stops following and closes its watch", function()
    local path = followed_file()
    n.exec_lua("_G.following.unwatch(vim.api.nvim_get_current_buf())")
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.changed_outside(path)
    eq({ { "on disk" }, 0 }, { r.buffer(), open_watches() })
  end)

  t.it("a change reported just before the buffer is wiped is dropped", function()
    local path = followed_file()
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.report_change(path)
    n.command("bwipeout")
    r.settle()
    eq("", n.api.nvim_get_vvar("errmsg"))
  end)

  t.it("unwatching a buffer that is not followed does nothing", function()
    followed_file()
    n.command("enew")
    n.exec_lua("_G.following.unwatch(vim.api.nvim_get_current_buf())")
    eq(1, open_watches())
  end)

  t.it("a buffer in a folder that does not exist yet follows once the folder is there", function()
    r.fake_loop()
    local folder = r.folder() .. "/later"
    r.open(folder .. "/note.txt")
    r.follow()
    n.fn.mkdir(folder)
    n.command("write")
    r.follow()
    r.file(folder, "note.txt", { "two two" })
    r.changed_outside(folder .. "/note.txt")
    eq({ { "two two" }, 1 }, { r.buffer(), open_watches() })
  end)

  t.it("watching a help buffer starts no watch", function()
    r.fake_loop()
    n.command("help help")
    r.follow()
    eq(0, open_watches())
  end)

  t.it("watching a buffer with no name starts no watch", function()
    r.fake_loop()
    r.follow()
    eq(0, open_watches())
  end)

  t.it("closing the watcher closes its watches", function()
    followed_file()

    n.exec_lua("_G.following.close()")

    eq(0, open_watches())
  end)

  t.it("closing the watcher drops changes already reported", function()
    local path = followed_file()
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.report_change(path)

    n.exec_lua("_G.following.close()")
    r.settle()

    eq({ "on disk" }, r.buffer())
  end)

  t.it("a buffer saved into another folder follows the new folder with one watch", function()
    followed_file()
    local moved = r.folder() .. "/note.txt"
    n.command("saveas " .. n.fn.fnameescape(moved))
    r.follow()
    r.file(vim.fs.dirname(moved), "note.txt", { "two two" })
    r.changed_outside(moved)
    eq({ { "two two" }, 1 }, { r.buffer(), open_watches() })
  end)
end)
