local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local s = Helpers.saving("savetools")
local eq = t.eq

-- Stands in for sudo: it keeps what arrives on stdin and its arguments, then runs the command.
local fake_sudo = function(exit_code)
  local folder = s.folder()
  n.fn.writefile({
    "#!/bin/sh",
    "IFS= read -r password",
    ('printf "%%s" "$password" > %s/password'):format(folder),
    ('printf "%%s " "$@" > %s/arguments'):format(folder),
    exit_code and ("echo 'Sorry, try again.' >&2; exit " .. exit_code) or 'shift 3; exec "$@"',
  }, folder .. "/sudo")
  n.fn.setfperm(folder .. "/sudo", "rwxr-xr-x")
  n.exec_lua("vim.env.PATH = ... .. ':' .. vim.env.PATH", folder)
  return folder
end

local until_asked = function()
  vim.wait(2000, function()
    return n.api.nvim_get_mode().mode ~= "n"
  end, 10)
end

local sudo_save = function(password)
  n.async_meths.nvim_exec_lua([[require("pantry.savetools").sudo()]], {})
  until_asked()
  Helpers.type_keys(password, "<CR>")
  n.exec_lua("vim.wait(200)")
end

t.describe("savetools sudo", function()
  Helpers.new_child()

  t.it("sudo() takes the password and writes the file through sudo", function()
    s.setup()
    local sudo = fake_sudo()
    local path = s.changed_file()
    sudo_save("hunter2")
    eq({ "changed" }, s.on_disk(path))
    eq(false, n.api.nvim_get_option_value("modified", { buf = 0 }))
    eq({ "hunter2" }, n.fn.readfile(sudo .. "/password"))
    eq(true, vim.startswith(n.fn.readfile(sudo .. "/arguments")[1], "-S -p  cp "))
    eq({ "savetools: saved note.txt with sudo" }, s.notices())
  end)

  t.it("sudo() keeps the file's mode", function()
    s.setup()
    fake_sudo()
    local path = s.changed_file()
    n.fn.setfperm(path, "rw-r-----")
    sudo_save("hunter2")
    eq("rw-r-----", n.fn.getfperm(path))
  end)

  t.it("sudo() does nothing when you give no password", function()
    s.setup()
    local sudo = fake_sudo()
    local path = s.changed_file()
    sudo_save("")
    eq({ "on disk" }, s.on_disk(path))
    eq(0, n.fn.filereadable(sudo .. "/password"))
  end)

  t.it("sudo() refuses a file that changed on disk", function()
    s.setup()
    local sudo = fake_sudo()
    local path = s.changed_file()
    n.exec_lua("vim.wait(20)")
    n.fn.writefile({ "theirs" }, path)
    n.exec_lua([[require("pantry.savetools").sudo()]])
    eq({ "theirs" }, s.on_disk(path))
    eq(0, n.fn.filereadable(sudo .. "/password"))
    eq({ "savetools: did not save note.txt with sudo, because it changed on disk" }, s.notices())
  end)

  t.it("sudo() says what sudo said when it fails, and keeps the buffer changed", function()
    s.setup()
    fake_sudo(1)
    local path = s.changed_file()
    sudo_save("wrong")
    eq({ "on disk" }, s.on_disk(path))
    eq(true, n.api.nvim_get_option_value("modified", { buf = 0 }))
    eq({ "savetools: sudo did not save note.txt: Sorry, try again." }, s.notices())
  end)

  t.it("sudo() shows the file a link points to, with its owner and mode", function()
    s.setup()
    local path = s.file(s.folder(), "real.txt")
    n.fn.setfperm(path, "rw-r-----")
    local link = s.folder() .. "/link.txt"
    n.exec_lua("vim.uv.fs_symlink(...)", path, link)
    s.open(link)
    n.exec_lua([[
    vim.fn.inputsecret = function(prompt)
      _G.prompt = prompt
      return ""
    end
    require("pantry.savetools").sudo()
  ]])
    local owner = n.fn.system("id -un"):gsub("%s+$", "")
    eq(
      ("Save %s with sudo? Owner %s, mode 640.\nPassword, or nothing to cancel: "):format(path, owner),
      n.exec_lua("return _G.prompt")
    )
  end)

  t.it("sudo() leaves the password out of the messages and the command history", function()
    s.setup()
    fake_sudo()
    s.changed_file()
    sudo_save("hunter2")
    local seen = n.exec_capture("messages") .. n.exec_capture("history all")
    eq(nil, seen:find("hunter2", 1, true))
  end)
end)
