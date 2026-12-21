local t = require("test.testutil")

local commands = require("pantry.helptools.core.commands")

t.describe("helptools commands", function()
  t.it("reads a command that Lua creates with its description, arguments and bang", function()
    local text =
      'local x = 1\nvim.api.nvim_create_user_command("Oil", function() end, { desc = "Open oil", nargs = "?", bang = true })\n'

    local found = commands({ { path = "plugin/oil.lua", text = text } })

    t.eq({
      rows = {
        {
          name = "Oil",
          desc = "Open oil",
          nargs = "?",
          bang = true,
          range = false,
          buffer = false,
          path = "plugin/oil.lua",
          line = 2,
          places = { { path = "plugin/oil.lua", line = 2 } },
        },
      },
      skipped = 0,
    }, found)
  end)
end)
