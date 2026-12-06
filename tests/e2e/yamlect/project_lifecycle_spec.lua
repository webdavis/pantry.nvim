local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect project lifecycle", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  for _, case in ipairs({
    { "keeps explicit approval across setup", "setup", "yaml.ansible" },
    { "stops classifying from project rules after disable", "disable", "yaml" },
  }) do
    t.it(case[1], function()
      local filetype = n.exec_lua(function(action)
        local root = vim.fn.tempname()
        vim.fn.mkdir(root .. "/.git", "p")
        vim.fn.writefile({
          "local is = ...",
          "return {{ type = is.ansible.playbook }}",
        }, root .. "/.yamlect.lua")
        vim.fn.writefile({ "name: deploy" }, root .. "/deploy.yml")
        vim.fn.writefile({ "name: backup" }, root .. "/backup.yml")
        local yamlect = require("pantry.yamlect")
        yamlect.setup()
        vim.cmd.edit(vim.fn.fnameescape(root .. "/deploy.yml"))
        vim.cmd.Yamlect("trust")

        yamlect[action]()
        vim.cmd.edit(vim.fn.fnameescape(root .. "/backup.yml"))

        return vim.bo.filetype
      end, case[2])

      t.eq(case[3], filetype)
    end)
  end
end)
