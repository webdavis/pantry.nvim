local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local r = require("tests.helpers.autoreload")()
local eq = t.eq

local followed_file = function()
  r.fake_loop()
  r.neovim_watches_files()
  local path = r.file(r.folder(), "note.txt")
  r.open(path)
  r.follow()
  return path
end

local followed_missing_file = function()
  r.fake_loop()
  r.neovim_watches_files()
  local path = r.folder() .. "/note.txt"
  r.open(path)
  r.follow()
  return path
end

t.describe("autoreload with neovim", function()
  Helpers.new_child()

  t.it("a file that appears after the buffer opened is still loaded", function()
    local path = followed_missing_file()
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.changed_outside(path)
    eq({ "two two" }, r.buffer())
  end)

  t.it("a file that Neovim found gone is reloaded when it is created again", function()
    local path = followed_file()
    n.fn.delete(path)
    r.changed_outside(path)
    n.exec_lua("_G.following.gone(vim.api.nvim_get_current_buf())")
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.changed_outside(path)
    eq({ "two two" }, r.buffer())
  end)

  t.it("a file loaded from Neovim's choice is left to native watching afterward", function()
    local path = followed_missing_file()
    n.exec_lua([[
      vim.bo.autoread = false
      require("pantry.autoreload.buffers").attach(_G.following)
    ]])
    r.file(vim.fs.dirname(path), "note.txt", { "first load" })
    r.report_change(path)

    n.exec_lua([[
      vim.api.nvim_input("l")
      _G.loop.settle()
    ]])
    local first_load = r.buffer()
    n.exec_lua("vim.bo.autoread = true")
    r.file(vim.fs.dirname(path), "note.txt", { "second change" })
    r.changed_outside(path)

    eq({ { "first load" }, { "first load" } }, { first_load, r.buffer() })
  end)

  t.it("Neovim warns about a file that appears under unsaved changes", function()
    local path = followed_missing_file()
    r.change({ "mine" })
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.changed_outside(path)
    eq({ { "mine" }, "W13" }, { r.buffer(), n.api.nvim_get_vvar("warningmsg"):match("^W13") })
  end)
end)
