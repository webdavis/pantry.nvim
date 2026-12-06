local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect checkhealth", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  for _, file in ipairs({ "deploy.yml", ".yamlect.lua" }) do
    t.it("reports the project's trust and skipped rules when checking from " .. file, function()
      local result = n.exec_lua(function(current)
        local root = vim.fn.tempname()
        vim.fn.mkdir(root .. "/.git", "p")
        vim.fn.writefile({
          "local is = ...",
          'return {{ type = "not a catalog type" }, { type = function()',
          "  vim.g.yamlect_health_calls = (vim.g.yamlect_health_calls or 0) + 1",
          "  return is.kubernetes",
          "end }}",
        }, root .. "/.yamlect.lua")
        vim.fn.writefile({ "name: deploy" }, root .. "/deploy.yml")
        require("pantry").setup({ yamlect = { trusted_folders = { root } } })
        vim.cmd.edit(vim.fn.fnameescape(root .. "/deploy.yml"))
        if current == ".yamlect.lua" then
          vim.cmd.edit(vim.fn.fnameescape(root .. "/" .. current))
        end

        vim.cmd.checkhealth("pantry")
        vim.wait(500, function()
          return vim.api.nvim_buf_line_count(0) > 1
        end)

        return { table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n"), vim.g.yamlect_health_calls }
      end, file)

      t.matches("yamlect is on", result[1])
      t.matches("Project rules: trusted .*%.yamlect%.lua", result[1])
      t.matches("project rule 1%.type: expected a yamlect type", result[1])
      t.eq(1, result[2])
    end)
  end
end)
