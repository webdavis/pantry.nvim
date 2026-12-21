local t = require("test.testutil")
local eq = t.eq

t.describe("ansible actions", function()
  t.it("names each action the parts provide, with its description and modes", function()
    local provided = {}
    for _, entry in ipairs(vim.fn.glob("lua/pantry/ansible/*/init.lua", true, true)) do
      local part = entry:match("^lua/pantry/ansible/([^/]+)/init%.lua$")
      for name, action in pairs(require("pantry.ansible." .. part).actions) do
        provided[name] = { desc = action.desc, modes = action.modes }
      end
    end

    eq(provided, require("pantry.ansible.actions"))
  end)
end)
