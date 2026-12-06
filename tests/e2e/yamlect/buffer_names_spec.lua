local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect buffer names", function()
  Helpers.new_child([[vim.cmd.filetype("on"); require("pantry.yamlect").setup()]])

  t.it("clears the published decision immediately after a rename away from YAML", function()
    local result = n.exec_lua(function()
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.tempname() .. ".yml"))
      assert(vim.b.yamlect_type == "yaml")

      vim.cmd.file(vim.fn.fnameescape(vim.fn.tempname() .. ".json"))

      return { vim.bo.filetype, vim.b.yamlect_type }
    end)

    t.eq({ "yaml" }, result)
  end)

  t.it("leaves a backup with a non-YAML suffix to Neovim", function()
    local result = n.exec_lua(function()
      local folder = vim.fn.tempname()
      vim.fn.mkdir(folder, "p")
      local path = folder .. "/compose.yml~"
      vim.fn.writefile({ "services: {}" }, path)

      vim.cmd.edit(vim.fn.fnameescape(path))

      return { vim.bo.filetype, vim.b.yamlect_type }
    end)

    t.eq({ "yaml" }, result)
  end)
end)
