local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect rules file saves", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("rechecks open YAML when a trusted rules file is changed and saved", function()
    local result = n.exec_lua(function()
      local root = vim.fn.tempname()
      local rules = root .. "/.yamlect.lua"
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.writefile({ "local is = ...", "return {{ type = is.ansible.playbook }}" }, rules)
      vim.fn.writefile({ "name: deploy" }, root .. "/deploy.yml")
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(root .. "/deploy.yml"))
      local deploy = vim.api.nvim_get_current_buf()
      yamlect.trust(deploy)
      local before = vim.bo.filetype
      vim.cmd.edit(vim.fn.fnameescape(rules))
      vim.api.nvim_buf_set_lines(0, 0, 0, false, { "vim.g.yamlect_unreviewed_ran = true" })

      vim.cmd.write()

      return { before, vim.bo[deploy].filetype, yamlect.explain(deploy).project.state, vim.g.yamlect_unreviewed_ran }
    end)

    t.eq({ "yaml.ansible", "yaml", "untrusted" }, result)
  end)
end)
