local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect idle project prompt", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("asks at most once per root across setup calls", function()
    local result = n.exec_lua(function()
      local root = vim.fn.tempname()
      local rules = root .. "/.yamlect.lua"
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.writefile({ "vim.g.yamlect_project_ran = true", "return {}" }, rules)
      vim.fn.writefile({ "name: deploy" }, root .. "/deploy.yml")
      vim.fn.writefile({ "name: backup" }, root .. "/backup.yml")
      local prompts = {}
      vim.api.nvim_list_uis = function()
        return { {} }
      end
      vim.fn.confirm = function(message, choices, default)
        prompts[#prompts + 1] = { message, choices, default }
        return default
      end
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(root .. "/deploy.yml"))

      vim.api.nvim_exec_autocmds("SafeState", { modeline = false })
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(root .. "/backup.yml"))
      vim.api.nvim_exec_autocmds("SafeState", { modeline = false })

      return #prompts
    end)

    t.eq(1, result)
  end)

  t.it("does not ask from inside filetype detection", function()
    local prompts = n.exec_lua(function()
      local root = vim.fn.tempname()
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.writefile({ "return {}" }, root .. "/.yamlect.lua")
      vim.fn.writefile({ "name: deploy" }, root .. "/deploy.yml")
      vim.api.nvim_list_uis = function()
        return { {} }
      end
      local calls = 0
      vim.fn.confirm = function()
        calls = calls + 1
        return 1
      end
      require("pantry.yamlect").setup()

      vim.cmd.edit(vim.fn.fnameescape(root .. "/deploy.yml"))

      return calls
    end)

    t.eq(0, prompts)
  end)

  t.it("opens the rules for review without trusting or executing them", function()
    local result = n.exec_lua(function()
      local root = vim.fn.tempname() .. " with spaces"
      local rules = root .. "/.yamlect.lua"
      vim.fn.mkdir(root .. "/.git", "p")
      vim.fn.writefile({ "vim.g.yamlect_project_ran = true", "return {}" }, rules)
      vim.fn.writefile({ "name: deploy" }, root .. "/deploy.yml")
      vim.api.nvim_list_uis = function()
        return { {} }
      end
      vim.fn.confirm = function()
        return 2
      end
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(root .. "/deploy.yml"))
      local deploy = vim.api.nvim_get_current_buf()

      vim.api.nvim_exec_autocmds("SafeState", { modeline = false })

      return {
        vim.uv.fs_realpath(vim.api.nvim_buf_get_name(0)),
        vim.bo.readonly,
        yamlect.explain(deploy).project.state,
        vim.g.yamlect_project_ran == nil,
        vim.uv.fs_realpath(rules),
      }
    end)

    t.eq({ result[5], true, "untrusted", true, result[5] }, result)
  end)
end)
