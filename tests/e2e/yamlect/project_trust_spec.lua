local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect trust command", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("applies trust to already open YAML without running the file before approval", function()
    local result = n.exec_lua(function()
      local root = vim.fn.tempname()
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.mkdir(root .. "/ops", "p")
      vim.fn.writefile({
        "local is = ...",
        "vim.g.yamlect_project_ran = true",
        'return {{ glob = "ops/*.yml", type = is.ansible.playbook }}',
      }, root .. "/.yamlect.lua")
      vim.fn.writefile({ "name: compose" }, root .. "/ops/compose.yml")
      vim.fn.writefile({ "name: deploy" }, root .. "/ops/deploy.yml")
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(root .. "/ops/compose.yml"))
      local compose = vim.api.nvim_get_current_buf()
      vim.cmd.edit(vim.fn.fnameescape(root .. "/ops/deploy.yml"))
      local before = { vim.b[compose].yamlect_type, vim.b.yamlect_type, vim.g.yamlect_project_ran == nil }

      vim.cmd.Yamlect("trust")

      return { before, vim.b[compose].yamlect_type, vim.b.yamlect_type, vim.g.yamlect_project_ran }
    end)

    t.eq({ { "docker-compose", "yaml", true }, "ansible.playbook", "ansible.playbook", true }, result)
  end)
end)
