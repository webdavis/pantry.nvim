local t = require("test.testutil")

local make_sut = function()
  return require("pantry.keytools.config")
end

t.describe("keytools config of live values", function()
  t.it("marks no key as a toggle by default, and rejects toggles that are not keys to functions", function()
    local config = make_sut()

    local problem = function(toggles)
      return select(2, pcall(config.resolve, { toggles = toggles }))
    end

    t.eq({}, config.resolve({}).toggles)
    t.eq(true, problem("wrap"):find("pantry.keytools.toggles: expected table", 1, true) ~= nil)
    t.eq(true, problem({ ["<leader>uw"] = true }):find("pantry.keytools.toggles.<leader>uw", 1, true) ~= nil)
    t.eq(true, (pcall(config.resolve, { toggles = { ["<leader>uw"] = function() end } })))
  end)
end)
