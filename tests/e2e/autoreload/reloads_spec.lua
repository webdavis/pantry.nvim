local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local r = require("tests.helpers.autoreload")()
local eq = t.eq

local followed_file = function()
  r.fake_loop()
  local path = r.file(r.folder(), "note.txt")
  r.open(path)
  r.follow()
  return path
end

local followed_missing_file = function()
  r.fake_loop()
  local path = r.folder() .. "/note.txt"
  r.open(path)
  r.follow()
  return path
end

t.describe("autoreload reloads", function()
  Helpers.new_child()

  t.it("a buffer reloads after an in-place write", function()
    local path = followed_file()
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.changed_outside(path)
    eq({ "two two" }, r.buffer())
  end)

  t.it("a buffer reloads each time a writer replaces the file by rename", function()
    local path = followed_file()
    for _, text in ipairs({ "two two", "three three three" }) do
      local staged = r.file(vim.fs.dirname(path), "staged.txt", { text })
      n.fn.rename(staged, path)
      r.changed_outside(path)
      eq({ text }, r.buffer())
      r.go_live()
    end
  end)

  t.it("a buffer reloads when its file is deleted and created again", function()
    local path = followed_file()
    n.fn.delete(path)
    r.changed_outside(path)
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.report_change(path)
    r.go_live()
    r.settle()
    eq({ "two two" }, r.buffer())
  end)

  t.it("a buffer loads a file that appears after the buffer opened", function()
    local path = followed_missing_file()
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.changed_outside(path)
    eq({ "two two" }, r.buffer())
  end)

  t.it("a local noautoread asks before loading a file that appears", function()
    local path = followed_missing_file()
    n.api.nvim_set_option_value("autoread", true, { scope = "global" })
    n.api.nvim_set_option_value("autoread", false, { buf = 0 })

    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.changed_outside(path)

    eq({ { "" }, "W13" }, { r.buffer(), n.api.nvim_get_vvar("warningmsg"):match("^W13") })
  end)

  t.it("a buffer with unsaved changes keeps them when its file changes", function()
    local path = followed_file()
    r.change({ "mine" })
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.changed_outside(path)
    eq({ "mine" }, r.buffer())
  end)

  t.it("a change to another file in the folder does not read the buffer again", function()
    local path = followed_missing_file()
    n.exec_lua([[
      _G.reads = 0
      vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
        callback = function()
          _G.reads = _G.reads + 1
        end,
      })
    ]])
    r.file(vim.fs.dirname(path), "other.txt")
    r.changed_outside(path)
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.changed_outside(path)
    r.file(vim.fs.dirname(path), "other.txt", { "more" })
    r.changed_outside(path)
    eq({ { "two two" }, 1 }, { r.buffer(), n.exec_lua("return _G.reads") })
  end)
end)
