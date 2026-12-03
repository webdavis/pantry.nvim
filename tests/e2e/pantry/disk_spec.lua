local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

local watching = function()
  return n.exec_lua([[return #vim.api.nvim_get_autocmds({ group = "pantry.disk" }) > 0]])
end

t.describe("pantry disk watcher", function()
  Helpers.new_child()

  t.it("stops when the last jar that uses it is disabled", function()
    n.exec_lua([[require("pantry").setup({ autosave = {}, savetools = {} })]])

    n.exec_lua([[require("pantry.savetools").disable()]])
    local with_autosave_left = watching()
    n.exec_lua([[require("pantry.autosave").disable()]])

    eq({ true, false }, { with_autosave_left, watching() })
  end)

  t.it("notes a save made while it was stopped when it starts again", function()
    local path = n.fn.tempname()
    n.fn.writefile({ "one" }, path)
    n.command("edit " .. path)
    n.exec_lua([[require("pantry.savetools").setup()]])
    n.exec_lua([[require("pantry.savetools").disable()]])
    n.api.nvim_buf_set_lines(0, 0, -1, false, { "two" })
    n.command("sleep 20m | write")

    n.exec_lua([[require("pantry.savetools").setup()]])

    eq("same", n.exec_lua([[return require("pantry.disk").state(0)]]))
  end)
end)
