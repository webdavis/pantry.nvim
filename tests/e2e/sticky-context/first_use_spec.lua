local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

local is_loaded = function(name)
  return n.exec_lua("return " .. ("package.loaded[%q] ~= nil"):format(name))
end

t.describe("sticky-context first use", function()
  Helpers.new_child([[require("pantry.sticky-context").setup()]])

  t.it("setup loads no coverage reader before a function is pinned", function()
    n.api.nvim_input("j")

    t.eq(false, is_loaded("pantry.sticky-context.read.coverage_editor"))
  end)

  t.it("setup loads no source reader before a line is pinned", function()
    n.api.nvim_input("j")

    t.eq(false, is_loaded("pantry.sticky-context.read.source"))
  end)

  t.it("setup loads no LSP reader before a function is pinned", function()
    n.api.nvim_input("j")

    t.eq(false, is_loaded("pantry.sticky-context.read.lsp_editor"))
  end)

  t.it("setup loads no test report reader before a test is pinned", function()
    n.api.nvim_input("j")

    t.eq(false, is_loaded("pantry.sticky-context.read.test_reports"))
  end)
end)
