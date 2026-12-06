local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect trusting a loaded rules buffer", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("approves the buffer text rather than different bytes on disk", function()
    local result = n.exec_lua(function()
      local root = vim.fn.tempname()
      local path = root .. "/.yamlect.lua"
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.writefile({ "vim.g.yamlect_disk_ran = true\r", "return {}\r", "" }, path, "b")
      vim.fn.writefile({ "name: deploy" }, root .. "/deploy.yml")
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(path))
      local rules = vim.api.nvim_get_current_buf()
      vim.api.nvim_buf_set_lines(rules, 0, -1, false, {
        "local is = ...",
        "return {{ type = is.ansible.playbook }}",
      })
      vim.cmd.edit(vim.fn.fnameescape(root .. "/deploy.yml"))

      vim.cmd.Yamlect("trust")
      local before_write = yamlect.explain().project.state
      vim.api.nvim_buf_call(rules, vim.cmd.write)

      return { before_write, vim.bo.filetype, yamlect.explain().project.state, vim.g.yamlect_disk_ran }
    end)

    t.eq({ "untrusted", "yaml.ansible", "trusted" }, result)
  end)
end)
