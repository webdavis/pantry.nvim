local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local s = Helpers.saving()
local eq = t.eq

local count_writes = function()
  n.exec_lua([[
    _G.writes = 0
    vim.api.nvim_create_autocmd("BufWritePre", {
      callback = function()
        _G.writes = _G.writes + 1
      end,
    })
  ]])
end

t.describe("autosave skips", function()
  Helpers.new_child()

  t.it("a buffer with no changes is not written", function()
    s.setup()
    count_writes()
    s.open(s.file(s.folder(), "note.txt"))
    s.leave()
    eq(0, n.exec_lua("return _G.writes"))
  end)

  t.it("a buffer with no name is left alone", function()
    s.setup()
    count_writes()
    s.change()
    s.leave()
    eq(0, n.exec_lua("return _G.writes"))
  end)

  t.it("a file that is not on disk yet is never created", function()
    s.setup()
    local path = s.folder() .. "/new.txt"
    s.open(path)
    s.change()
    s.leave()
    eq(0, n.fn.filereadable(path))
  end)

  t.it("a filetype in skip is left alone", function()
    s.setup({ skip = { "markdown" } })
    local path = s.changed_file("note.md")
    s.leave()
    eq({ "on disk" }, s.on_disk(path))
  end)

  t.it("a buffer that condition turns down is left alone", function()
    n.exec_lua([[
    require("pantry").setup({
      autosave = {
        condition = function(buf)
          return not vim.api.nvim_buf_get_name(buf):find("secret", 1, true)
        end,
      },
    })
  ]])
    local secret = s.changed_file("secret.txt")
    s.leave()
    local plain = s.changed_file("plain.txt")
    s.leave()
    eq({ { "on disk" }, { "changed" } }, { s.on_disk(secret), s.on_disk(plain) })
  end)

  t.it("vim.b.pantry_autosave = false leaves that one buffer alone", function()
    s.setup()
    local path = s.changed_file()
    n.api.nvim_buf_set_var(0, "pantry_autosave", false)
    s.leave()
    eq({ "on disk" }, s.on_disk(path))
  end)

  t.it("a decrypted Ansible vault is left alone", function()
    s.setup()
    local path = s.changed_file()
    n.api.nvim_buf_set_var(0, "pantry_ansible_vault", true)
    s.leave()
    eq({ "on disk" }, s.on_disk(path))
  end)

  t.it("a help or terminal buffer is left alone", function()
    s.setup()
    count_writes()
    local path = s.changed_file()
    n.api.nvim_set_option_value("buftype", "nofile", { buf = 0 })
    s.leave()
    eq({ 0, { "on disk" } }, { n.exec_lua("return _G.writes"), s.on_disk(path) })
  end)
end)
