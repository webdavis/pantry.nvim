local t = require("test.testutil")
local Helpers = require("tests.helpers")
local repos = require("tests.helpers.packtools_repos")
local n = Helpers.n

local counted = function(name)
  return { ("vim.b.%s = (vim.b.%s or 0) + 1"):format(name, name) }
end

t.describe("packtools file type plugins of a plugin a buffer wakes", function()
  local home

  t.before_each(function()
    home = repos.home()
    repos.start(home)
    n.exec_lua("vim.filetype.add({ extension = { foo = 'foo' } })")
  end)

  t.after_each(function()
    vim.fn.delete(home, "rf")
  end)

  t.it("runs the ftplugin of a plugin loaded by a file type once on the buffer that woke it", function()
    local repo = repos.repository(home, "fooplug", { ["ftplugin/foo.lua"] = counted("ftplugin") })
    n.exec_lua(
      [[require("pantry.packtools").setup({ plugins = { { src = ..., when = { event = "FileType", pattern = "foo" } } } })]],
      repo
    )

    n.command("edit " .. vim.fn.fnameescape(home .. "/main.foo"))

    t.eq(1, n.exec_lua("vim.wait(2000, function() return vim.b.ftplugin ~= nil end) return vim.b.ftplugin"))
  end)

  t.it("runs it once when the plugin wakes before the file type is set and Neovim sources it too", function()
    local repo = repos.repository(home, "fooplug", { ["ftplugin/foo.lua"] = counted("ftplugin") })
    n.exec_lua(
      [[require("pantry.packtools").setup({ plugins = { { src = ..., when = { event = "BufReadPre", pattern = "*.foo" } } } })]],
      repo
    )
    n.command("filetype plugin on")
    vim.fn.writefile({}, home .. "/main.foo")

    n.command("edit " .. vim.fn.fnameescape(home .. "/main.foo"))

    t.eq(
      { 1, true },
      n.exec_lua([[
        vim.wait(2000, function() return vim.b.ftplugin ~= nil end)
        vim.wait(200)
        return { vim.b.ftplugin, #vim.api.nvim_get_autocmds({ group = "filetypeplugin" }) > 0 }
      ]])
    )
  end)

  t.it("runs the plugin's after ftplugin too, once, after its ftplugin", function()
    local repo = repos.repository(home, "fooplug", {
      ["ftplugin/foo.lua"] = { "vim.b.order = (vim.b.order or '') .. 'ftplugin '" },
      ["after/ftplugin/foo.lua"] = { "vim.b.order = (vim.b.order or '') .. 'after '" },
    })
    n.exec_lua(
      [[require("pantry.packtools").setup({ plugins = { { src = ..., when = { event = "FileType", pattern = "foo" } } } })]],
      repo
    )

    n.command("edit " .. vim.fn.fnameescape(home .. "/main.foo"))

    t.eq(
      "ftplugin after ",
      n.exec_lua("vim.wait(2000, function() return vim.b.order ~= nil end) vim.wait(200) return vim.b.order")
    )
  end)
end)
