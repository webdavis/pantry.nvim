local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local r = require("tests.helpers.autoreload")()
local eq = t.eq

local attach = function()
  n.exec_lua([[
    _G.reloads = {}
    require("pantry.autoreload.report").attach(function(buf, old, new)
      table.insert(_G.reloads, { buf = buf, old = old, new = new })
    end)
  ]])
end

local reloads = function()
  return n.exec_lua("return _G.reloads")
end

t.describe("autoreload report", function()
  Helpers.new_child()
  t.before_each(r.without_neovim_watching)

  t.it("a reload is reported with the lines before and after", function()
    local path = r.file(r.folder(), "note.txt")
    attach()
    r.open(path)
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    n.command("checktime")
    eq({ { buf = n.api.nvim_get_current_buf(), old = { "on disk" }, new = { "two two" } } }, reloads())
  end)

  t.it("a buffer that was open before is reported too", function()
    local path = r.file(r.folder(), "note.txt")
    r.open(path)
    attach()
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    n.command("checktime")
    eq({ { buf = n.api.nvim_get_current_buf(), old = { "on disk" }, new = { "two two" } } }, reloads())
  end)

  t.it("a named special buffer does not establish a reload baseline", function()
    local folder = r.folder()
    r.open(r.file(folder, "note.txt"))
    n.api.nvim_set_option_value("buftype", "acwrite", { buf = 0 })
    attach()

    n.api.nvim_set_option_value("buftype", "", { buf = 0 })
    r.file(folder, "note.txt", { "two two" })
    n.command("edit")

    eq({}, reloads())
  end)

  t.it("a decrypted Ansible vault is never reported", function()
    local path = r.file(r.folder(), "vault.yml")
    r.open(path)
    n.api.nvim_buf_set_var(0, "pantry_ansible_vault", true)
    attach()

    r.file(vim.fs.dirname(path), "vault.yml", { "two two" })
    n.command("checktime")

    eq({}, reloads())
  end)

  t.it("lines you saved yourself are not reported as changed later", function()
    local path = r.file(r.folder(), "note.txt")
    r.open(path)
    attach()
    r.change({ "mine" })
    n.command("write")
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    n.command("checktime")
    eq({ "mine" }, reloads()[1].old)
  end)

  t.it("a file that appears after its buffer opened is reported", function()
    local path = r.folder() .. "/note.txt"
    attach()
    r.open(path)
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    n.command("edit")
    eq({ { buf = n.api.nvim_get_current_buf(), old = { "" }, new = { "two two" } } }, reloads())
  end)

  t.it("a deleted buffer that is opened again is not a reload", function()
    local path = r.file(r.folder(), "note.txt")
    r.open(path)
    attach()
    n.command("bdelete")
    r.file(vim.fs.dirname(path), "note.txt", { "two two" })
    r.open(path)
    eq({}, reloads())
  end)
end)
