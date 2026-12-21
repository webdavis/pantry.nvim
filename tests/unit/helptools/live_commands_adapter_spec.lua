local t = require("test.testutil")

local read_commands = require("pantry.helptools.adapters.live_commands")

t.describe("helptools live commands adapter", function()
  t.after_each(function()
    pcall(vim.api.nvim_del_user_command, "HelptoolsProbe")
  end)

  t.it("reads a command with the file and line of the Lua function behind it", function()
    local line = debug.getinfo(1, "l").currentline + 1
    vim.api.nvim_create_user_command("HelptoolsProbe", function() end, { desc = "Probe", nargs = "?" })

    local probe = vim.iter(read_commands()):find(function(record)
      return record.name == "HelptoolsProbe"
    end)

    t.eq({ "Probe", "?", true, line }, {
      probe.desc,
      probe.nargs,
      vim.endswith(probe.file, "tests/unit/helptools/live_commands_adapter_spec.lua"),
      probe.line,
    })
  end)
end)
