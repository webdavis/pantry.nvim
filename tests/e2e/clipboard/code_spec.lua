local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n
local c = require("tests.helpers.clipboard").copying()
local eq = t.eq

local symbol_at = function(filetype, lines, cursor)
  c.open(lines, cursor)
  n.api.nvim_set_option_value("filetype", filetype, { buf = 0 })
  n.exec_lua([[require("pantry.clipboard").copy("symbol")]])
  return c.text()
end

t.describe("clipboard code", function()
  Helpers.new_child()

  t.it("symbol copies the nearest name: a method inside its class, or the class itself", function()
    local python = { "class Shelf:", "    size = 3", "", "    def jars(self):", "        return self.size" }
    c.setup()

    eq("jars", symbol_at("python", python, { 5, 8 }))
    eq("Shelf", symbol_at("python", python, { 2, 4 }))
  end)
end)
