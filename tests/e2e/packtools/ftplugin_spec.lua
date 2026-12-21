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
end)
