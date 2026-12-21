local t = require("test.testutil")

local commands = require("pantry.helptools.core.commands")

local names_of = function(found)
  return vim.tbl_map(function(row)
    return { row.name, row.nargs, row.line }
  end, found.rows)
end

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

  t.it("reads a command created through a local name for vim.api", function()
    local text = "local api = vim.api\napi.nvim_create_user_command('Run', run, { nargs = 1 })\n"

    local found = commands({ { path = "lua/run.lua", text = text } })

    t.eq({ { "Run", "1", 2 } }, names_of(found))
  end)

  t.it("reads a command whose name is a local string constant", function()
    local text = 'local NAME = "Grep"\nvim.api.nvim_create_user_command(NAME, grep, {})\n'

    local found = commands({ { path = "lua/grep.lua", text = text } })

    t.eq({ { "Grep", "0", 2 } }, names_of(found))
  end)
end)
