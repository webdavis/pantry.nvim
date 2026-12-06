local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect replacement failure", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("leaves detection running if the user has taken the command name", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup({ types = { ["docker-compose"] = { filetype = "yaml.kept" } } })
      local user_calls = 0
      vim.api.nvim_create_user_command("Yamlect", function()
        user_calls = user_calls + 1
      end, {})

      local ok = pcall(yamlect.setup)
      local enabled = yamlect.is_enabled()
      local folder = vim.fn.tempname()
      vim.fn.mkdir(folder, "p")
      vim.cmd.edit(vim.fn.fnameescape(folder .. "/compose.yml"))
      local filetype = vim.bo.filetype
      yamlect.disable()
      vim.cmd.Yamlect()

      return { ok, enabled, filetype, user_calls, vim.b.yamlect_type }
    end)

    t.eq({ false, true, "yaml.kept", 1 }, result)
  end)
end)
