local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local r = require("tests.helpers.autoreload")()
local eq = t.eq

local attach = function()
  n.exec_lua([[
    _G.calls = { watch = {}, unwatch = {}, gone = {} }
    require("pantry.autoreload.buffers").attach({
      watch = function(buf)
        table.insert(_G.calls.watch, buf)
      end,
      unwatch = function(buf)
        table.insert(_G.calls.unwatch, buf)
      end,
      gone = function(buf)
        table.insert(_G.calls.gone, buf)
      end,
    })
  ]])
end

local attach_then_forget = function()
  attach()
  n.exec_lua("_G.calls.watch = {}")
end

local calls = function(name)
  return n.exec_lua("return _G.calls[...]", name)
end

t.describe("autoreload buffers", function()
  Helpers.new_child()
  t.before_each(r.without_neovim_watching)

  t.it("a buffer that is already open is watched", function()
    r.open(r.file(r.folder(), "note.txt"))
    attach()
    eq({ n.api.nvim_get_current_buf() }, calls("watch"))
  end)

  t.it("a file opened afterwards is watched", function()
    attach_then_forget()
    r.open(r.file(r.folder(), "note.txt"))
    eq({ n.api.nvim_get_current_buf() }, calls("watch"))
  end)

  t.it("a buffer whose file does not exist yet is watched", function()
    attach_then_forget()
    r.open(r.folder() .. "/note.txt")
    eq({ n.api.nvim_get_current_buf() }, calls("watch"))
  end)

  t.it("a buffer is watched once it is saved under a name", function()
    attach_then_forget()
    r.change({ "mine" })
    n.command("write " .. n.fn.fnameescape(r.folder() .. "/note.txt"))
    eq({ n.api.nvim_get_current_buf() }, calls("watch"))
  end)

  t.it("a deleted buffer is unwatched", function()
    r.open(r.file(r.folder(), "note.txt"))
    local buf = n.api.nvim_get_current_buf()
    attach()
    n.command("bdelete")
    eq({ buf }, calls("unwatch"))
  end)

  t.it("a wiped buffer that was not listed is unwatched", function()
    r.open(r.file(r.folder(), "note.txt"))
    local buf = n.api.nvim_get_current_buf()
    n.api.nvim_set_option_value("buflisted", false, { buf = 0 })
    attach()
    n.command("bwipeout")
    eq({ buf }, calls("unwatch"))
  end)

  t.it("a buffer that is read again stays watched", function()
    r.open(r.file(r.folder(), "note.txt"))
    attach()
    n.command("edit")
    eq({}, calls("unwatch"))
  end)

  t.it("a file that is deleted raises no error", function()
    local path = r.file(r.folder(), "note.txt")
    r.open(path)
    attach()
    n.fn.delete(path)
    n.command("checktime")
    eq({ "", { "on disk" } }, { n.exec_capture("messages"), r.buffer() })
  end)

  t.it("Neovim still asks when a file changes under unsaved changes", function()
    local path = r.file(r.folder(), "note.txt")
    r.open(path)
    attach()
    r.change({ "mine" })
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    n.command("checktime")
    eq("ask", n.api.nvim_get_vvar("fcs_choice"))
  end)

  t.it("an earlier FileChangedShell handler can choose to reload", function()
    local path = r.file(r.folder(), "note.txt")
    r.open(path)
    n.exec_lua([[
      vim.bo.autoread = false
      vim.api.nvim_create_autocmd("FileChangedShell", {
        callback = function()
          vim.v.fcs_choice = "reload"
        end,
      })
    ]])
    r.setup({ flash = false, notify = false })

    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    n.command("checktime")

    eq({ "two two" }, r.buffer())
  end)

  t.it("the watcher is told when Neovim finds a file gone", function()
    local path = r.file(r.folder(), "note.txt")
    r.open(path)
    attach()
    n.fn.delete(path)
    n.command("checktime")
    eq({ n.api.nvim_get_current_buf() }, calls("gone"))
  end)

  t.it("a buffer is watched again when its name changes", function()
    r.open(r.file(r.folder(), "note.txt"))
    attach_then_forget()
    n.command("file " .. n.fn.fnameescape(r.folder() .. "/other.txt"))
    eq({ n.api.nvim_get_current_buf() }, calls("watch"))
  end)
end)
