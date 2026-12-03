local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local j = Helpers.jumping()
local eq = t.eq

local captured = function(capture)
  return n.exec_lua("return " .. ([[(function()
    local root = vim.treesitter.get_parser(0):parse()[1]:root()
    local query = vim.treesitter.query.get("swift", "textobjects")
    local found = {}
    for id, node in query:iter_captures(root, 0) do
      if query.captures[id] == %q then
        table.insert(found, vim.treesitter.get_node_text(node, 0))
      end
    end
    return found
  end)()]]):format(capture))
end

local swift = {
  "func run() {",
  "  let total = 3",
  '  var name: String = "x"',
  "}",
}

t.describe("jumps swift assignments", function()
  Helpers.jumps_child()

  t.it("Swift variables are assignment text objects", function()
    j.open("swift", swift)
    eq({ "let total = 3", 'var name: String = "x"' }, captured("assignment.outer"))
  end)

  t.it("Swift assignments split into a name and a value", function()
    j.open("swift", swift)
    eq({ "total", "name" }, captured("assignment.lhs"))
    eq({ "3", '"x"' }, captured("assignment.rhs"))
    eq({ "3", '"x"' }, captured("assignment.inner"))
  end)
end)
