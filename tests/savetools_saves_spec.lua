local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local s = Helpers.saving("savetools")
local eq = t.eq

local files_in = function(folder)
  local names = n.fn.readdir(folder)
  table.sort(names)
  return names
end

local settle = function()
  n.exec_lua("vim.wait(50)")
end

local fails = function(code, arg, pattern)
  t.matches(pattern, t.pcall_err(n.exec_lua, code, arg))
end

t.describe("savetools saves", function()
  Helpers.new_child()

  t.it("saving into a folder that does not exist makes the folder", function()
    s.setup()
    local root = s.folder()
    local path = root .. "/new/deeper/note.txt"
    s.open(path)
    s.change()
    n.command("silent write")
    eq({ "changed" }, s.on_disk(path))
    eq({ ("savetools: made the folder %s"):format(root .. "/new/deeper") }, s.notices())
  end)

  t.it("folders = false leaves a missing folder to Neovim", function()
    s.setup({ folders = false })
    local path = s.folder() .. "/new/note.txt"
    s.open(path)
    s.change()
    eq(false, pcall(n.command, "silent write"))
    eq(0, n.fn.filereadable(path))
  end)

  t.it("a slip such as :w] saves the buffer and leaves no stray file", function()
    s.setup()
    local path = s.changed_file()
    local folder = n.fn.fnamemodify(path, ":h")
    n.command("cd " .. folder)
    for _, slip in ipairs({ "w]", [[w\]], "w;", "w'" }) do
      s.change({ "after " .. slip })
      n.command("silent " .. slip)
      settle()
      eq({ "note.txt" }, files_in(folder))
      eq({ "after " .. slip }, s.on_disk(path))
      eq(false, n.api.nvim_get_option_value("modified", { buf = 0 }))
    end
    eq("savetools: saved note.txt, not a new file named ]. Use :w! to write that name", s.notices()[1])
  end)

  t.it(":w! with the same name writes it", function()
    s.setup()
    local path = s.changed_file()
    local folder = n.fn.fnamemodify(path, ":h")
    n.command("cd " .. folder)
    n.command("silent w! ]")
    settle()
    eq({ "]", "note.txt" }, files_in(folder))
  end)

  t.it("writing a copy under an ordinary name still works", function()
    s.setup()
    local path = s.changed_file()
    local folder = n.fn.fnamemodify(path, ":h")
    n.command("silent write " .. folder .. "/copy.txt")
    settle()
    eq({ "copy.txt", "note.txt" }, files_in(folder))
    eq({ "on disk" }, s.on_disk(path))
  end)

  t.it("saving a file that was deleted underneath warns that the save brings it back", function()
    s.setup()
    local path = s.changed_file()
    n.fn.delete(path)
    n.command("silent write")
    eq({ "changed" }, s.on_disk(path))
    eq({ "savetools: note.txt was gone from disk, and this save brought it back" }, s.notices())
  end)

  t.it("a save sets the filetype when the buffer has none", function()
    s.setup({ executable = false })
    local path = s.folder() .. "/deploy"
    s.open(path)
    eq("", n.api.nvim_get_option_value("filetype", { buf = 0 }))
    s.change({ "#!/bin/sh", "echo hello" })
    n.command("silent write")
    eq("sh", n.api.nvim_get_option_value("filetype", { buf = 0 }))
  end)

  t.it("notify = false silences the notes and keeps the warnings", function()
    s.setup({ notify = false })
    local root = s.folder()
    s.open(root .. "/new/note.txt")
    s.change()
    n.command("silent write")
    n.fn.delete(root .. "/new/note.txt")
    s.change({ "again" })
    n.command("silent write")
    eq({ "savetools: note.txt was gone from disk, and this save brought it back" }, s.notices())
  end)

  t.it("plain() saves once and says the save is plain while it writes", function()
    s.setup()
    n.exec_lua([[
    _G.kinds = {}
    vim.api.nvim_create_autocmd("BufWritePre", {
      callback = function(event)
        table.insert(_G.kinds, vim.b[event.buf].pantry_save or "by hand")
      end,
    })
  ]])
    local path = s.changed_file()
    s.call("plain")
    n.command("silent write!")
    eq({ "changed" }, s.on_disk(path))
    eq({ "plain", "by hand" }, n.exec_lua("return _G.kinds"))
  end)

  t.it("each setup starts from the defaults, and disable() stops the tools", function()
    local write_into_new_folder = function()
      s.open(s.folder() .. "/new/note.txt")
      s.change()
      return pcall(n.command, "silent write")
    end
    s.setup({ folders = false })
    s.setup()
    eq(true, write_into_new_folder())
    eq(true, n.exec_lua([[return require("pantry.savetools").is_enabled()]]))
    s.call("disable")
    eq(false, write_into_new_folder())
    eq(false, n.exec_lua([[return require("pantry.savetools").is_enabled()]]))
  end)

  t.it("setup() names an option of the wrong type and stays off", function()
    local bad = function(opts, pattern)
      fails("require('pantry.savetools').setup(...)", opts, pattern)
    end
    bad({ notify = "no" }, "pantry%.savetools%.notify: expected boolean, got string")
    bad({ folders = 0 }, "pantry%.savetools%.folders: expected boolean, got number")
    bad({ executable = true }, "pantry%.savetools%.executable: expected false or a table, got true")
    bad({ executable = { always = "bin" } }, "pantry%.savetools%.executable%.always: expected a list of folders")
    eq(false, n.exec_lua([[return require("pantry.savetools").is_enabled()]]))
  end)
end)
