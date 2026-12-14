local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local eq = t.eq

t.describe("ansible project health", function()
  Helpers.new_child()

  t.it("checkhealth says whether the jar can read the project with the yaml parser", function()
    n.exec_lua("require('pantry').setup({ yamlect = {}, ansible = {} })")

    n.command("checkhealth pantry")

    local report = table.concat(n.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    eq(true, report:find("yaml tree-sitter parser is installed, so the jar can read", 1, true) ~= nil)
  end)
end)
