local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect project rule problems", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("stops an infinite rule callback and tries the next rule when opening a file", function()
    local result = n.exec_lua(function()
      local root = vim.fn.tempname()
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.writefile({
        "local is = ...",
        "return {{ type = function() while true do end end }, { type = is.ansible.playbook }}",
      }, root .. "/.yamlect.lua")
      vim.fn.writefile({ "name: deploy" }, root .. "/deploy.yml")
      local yamlect = require("pantry.yamlect")
      yamlect.setup({ trusted_folders = { root } })

      vim.cmd.edit(vim.fn.fnameescape(root .. "/deploy.yml"))
      local decision = yamlect.explain()

      return { vim.bo.filetype, decision.problems[1].message }
    end)

    t.eq({ "yaml.ansible", "step limit exceeded" }, result)
  end)
end)
