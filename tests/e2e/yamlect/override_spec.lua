local t = require("test.testutil")
local Helpers = require("tests.helpers")
local n = Helpers.n

t.describe("yamlect session overrides", function()
  Helpers.new_child([[vim.cmd.filetype("on")]])

  t.it("overrides a comment until reset without writing to disk", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      local path = vim.fn.tempname() .. ".yml"
      vim.fn.writefile({ "# yamlect: kubernetes" }, path)
      vim.cmd.edit(vim.fn.fnameescape(path))

      vim.cmd.Yamlect({ "set", "ansible.playbook" })
      local override = { vim.bo.filetype, vim.b.yamlect_type }
      vim.cmd.Yamlect("reset")

      return { override, { vim.bo.filetype, vim.b.yamlect_type }, vim.fn.readfile(path) }
    end)

    t.eq({ { "yaml.ansible", "ansible.playbook" }, { "yaml", "kubernetes" }, { "# yamlect: kubernetes" } }, result)
  end)

  t.it("applies the Lua mirror to only the selected buffer and keeps the override on save", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.tempname() .. ".yml"))
      local first = vim.api.nvim_get_current_buf()
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.tempname() .. ".yaml"))
      local second = vim.api.nvim_get_current_buf()

      yamlect.set(first, "helm.values")
      vim.api.nvim_buf_call(first, function()
        vim.api.nvim_buf_set_lines(first, 0, -1, false, { "- hosts: all" })
        vim.cmd.write()
      end)

      return { vim.b[first].yamlect_type, vim.b[second].yamlect_type }
    end)

    t.eq({ "helm.values", "yaml" }, result)
  end)

  t.it("rejects a namespace without disturbing the existing session decision", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.tempname() .. ".yml"))
      yamlect.set(0, "openapi")

      local ok, problem = pcall(yamlect.set, 0, "ansible")

      return { ok, problem, vim.b.yamlect_type }
    end)

    t.eq(false, result[1])
    t.matches("playbook", result[2])
    t.eq("openapi", result[3])
  end)

  t.it("lists usable dotted names when an unknown type is requested", function()
    local problem = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup({ types = { ["acme.bundle"] = {} } })
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.tempname() .. ".yml"))

      local _, message = pcall(yamlect.set, 0, "oops")

      return message
    end)

    t.matches("acme%.bundle", problem)
    t.matches("ansible%.playbook", problem)
  end)

  t.it("offers registered types through the picker", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup({ types = { ["acme.bundle"] = {} } })
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.tempname() .. ".yml"))
      vim.ui.select = function(items, _, on_choice)
        for _, item in ipairs(items) do
          if item == "acme.bundle" then
            on_choice(item)
            return
          end
        end
      end

      vim.cmd.Yamlect("set")

      return vim.b.yamlect_type
    end)

    t.eq("acme.bundle", result)
  end)

  t.it("completes subcommands and registered dotted names", function()
    local result = n.exec_lua(function()
      require("pantry.yamlect").setup({ types = { ["acme.bundle"] = {} } })

      return {
        vim.fn.getcompletion("Yamlect ", "cmdline"),
        vim.fn.getcompletion("Yamlect set acme.", "cmdline"),
      }
    end)

    t.eq({ { "deny", "explain", "reset", "set", "trust" }, { "acme.bundle" } }, result)
  end)

  t.it("leaves an existing selection alone when the picker is cancelled", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      vim.cmd.edit(vim.fn.fnameescape(vim.fn.tempname() .. ".yml"))
      yamlect.set(0, "openapi")
      vim.ui.select = function(_, _, on_choice)
        on_choice(nil)
      end

      yamlect.set(0)

      return vim.b.yamlect_type
    end)

    t.eq("openapi", result)
  end)

  t.it("does not apply a picker response to a replacement setup", function()
    local result = n.exec_lua(function()
      local yamlect = require("pantry.yamlect")
      yamlect.setup()
      local path = vim.fn.fnameescape(vim.fn.tempname() .. ".yml")
      vim.cmd.edit(path)
      local choose
      vim.ui.select = function(_, _, on_choice)
        choose = on_choice
      end
      yamlect.set(0)
      yamlect.setup()
      vim.cmd.edit(path)

      choose("ansible.playbook")

      return vim.b.yamlect_type
    end)

    t.eq("yaml", result)
  end)
end)
