local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

local is_loaded = function(name)
  return n.exec_lua("return " .. ("package.loaded[%q] ~= nil"):format(name))
end

t.describe("yamlect first use", function()
  Helpers.new_child([[require("pantry.yamlect").setup()]])

  t.it("setup loads no built-in detection before a file is opened", function()
    t.eq({ false, false }, { is_loaded("pantry.yamlect.builtin"), is_loaded("pantry.yamlect.builtin.paths") })
  end)
end)
