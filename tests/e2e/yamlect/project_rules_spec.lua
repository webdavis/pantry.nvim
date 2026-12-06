local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect project rules", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("applies trusted rules on open using paths relative to their folder", function()
    local result = n.exec_lua(function()
      local root = vim.fn.tempname()
      local rules = root .. "/infra/.yamlect.lua"
      local deploy = root .. "/infra/ops/deploy.yml"
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.mkdir(root .. "/infra/ops", "p")
      local lines = { "local is = ...", 'return {{ glob = "ops/*.yml", type = is.ansible.playbook }}' }
      vim.fn.writefile(lines, rules, "b")
      vim.fn.writefile({ "name: deploy" }, deploy)
      local yamlect = require("pantry.yamlect")
      yamlect.setup({
        rules = function(is)
          return { { type = is.gitlab } }
        end,
      })
      vim.cmd.edit(vim.fn.fnameescape(rules))
      assert(yamlect.trust())

      vim.cmd.edit(vim.fn.fnameescape(deploy))
      local decision = yamlect.explain()

      return { vim.bo.filetype, vim.b.yamlect_type, decision.source, decision.rule, decision.root, root .. "/infra" }
    end)

    t.eq({ "yaml.ansible", "ansible.playbook", "project", 1, result[6], result[6] }, result)
  end)

  t.it("does not run trusted rules for a filename-only lookup", function()
    local result = n.exec_lua(function()
      local root = vim.fn.tempname()
      local deploy = root .. "/deploy.yml"
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.writefile({ "vim.g.yamlect_project_ran = true", "return {}" }, root .. "/.yamlect.lua")
      require("pantry.yamlect").setup({ trusted_folders = { root } })

      local filetype = vim.filetype.match({ filename = deploy })

      return { filetype, vim.g.yamlect_project_ran }
    end)

    t.eq({ "yaml" }, result)
  end)
end)
