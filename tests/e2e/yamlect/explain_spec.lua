local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect explain", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("reports the decision and its skipped sources without running rules again", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      local calls = 0
      local notices = {}
      vim.notify = function(message)
        notices[#notices + 1] = message
      end
      yamlect.setup({
        rules = function(is)
          return {
            {
              type = function()
                calls = calls + 1
                error("user rule failed", 0)
              end,
            },
            { type = is.gitlab },
          }
        end,
      })
      local root = vim.fn.tempname()
      local path = root .. "/deploy.yml"
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.writefile({ "# yamlect: ansible", "key: value" }, path)
      vim.cmd.edit(vim.fn.fnameescape(path))
      vim.api.nvim_buf_set_lines(0, 0, -1, false, { "# yamlect: yaml" })

      vim.cmd.Yamlect("explain")
      local decision = yamlect.explain(0)

      return {
        decision.type,
        decision.filetype,
        decision.rule,
        decision.root == root,
        calls,
        notices[1],
      }
    end)

    t.eq({ "gitlab", "yaml.gitlab", 2, true, 1 }, { unpack(result, 1, 5) })
    t.matches("user rule 2", result[6])
    t.matches("comment line 1.*playbook", result[6])
    t.matches("user rule 1.*user rule failed", result[6])
  end)
end)
